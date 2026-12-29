require 'test_helper'

# Ciò che non è pubblicato non deve essere raggiungibile: né dagli elenchi, né con l'indirizzo
# diretto, né dall'albero, né dalle schede collegate.
class VisibilityTest < ActionDispatch::IntegrationTest
  setup do
    @group  = create_group('Gruppo A')
    @other  = create_group('Gruppo B')
    @public = create_fond('Fondo pubblico')
    @hidden = create_fond('Fondo nascosto', published: false)
    @trash  = create_fond('Fondo cestinato', trashed: true)
    # sottolivelli pubblicati sotto un livello che non lo è
    @child      = create_fond('Serie sotto nascosto', parent: @hidden)
    @grandchild = create_fond('Sottoserie sotto nascosto', parent: @child)
  end

  def assert_missing(*paths)
    paths.each do |path|
      get path
      assert_response :not_found, path
    end
  end

  test "complessi non pubblicati, nel cestino o sotto un livello non pubblicato" do
    [@hidden, @trash, @child, @grandchild].each do |fond|
      assert_missing "/fonds/#{fond.id}", "/fonds/#{fond.id}/tree.json", "/fonds/#{fond.id}/units",
                     "/fonds/#{fond.id}/units/list", "/groups/#{@group.id}/fonds/#{fond.id}"
    end
    get '/fonds'
    assert_select 'main a', text: 'Fondo pubblico'
    assert_no_match(/nascosto|cestinato/, response.body)
  end

  test "unità non pubblicate o di un complesso non visibile" do
    shown  = create_unit(@public, 'Unità visibile')
    secret = create_unit(@public, 'Unità segreta', published: false)
    under  = create_unit(@child, 'Unità sotto nascosto')
    assert_missing "/fonds/#{@public.id}/units/#{secret.id}", "/fonds/#{@child.id}/units/#{under.id}",
                   # unità giusta, complesso sbagliato
                   "/fonds/#{@public.id}/units/#{under.id}"
    get "/fonds/#{@public.id}/units/#{shown.id}"
    assert_response :success
    assert_no_match(/segreta/, response.body)
  end

  test "l'albero salta i livelli non pubblicati con tutto ciò che contengono" do
    shown = create_fond('Serie visibile', parent: @public)
    secret = create_fond('Serie segreta', parent: @public, published: false)
    create_fond('Sottoserie della segreta', parent: secret)
    get "/fonds/#{shown.id}/tree.json"
    assert_response :success
    assert_match(/Serie visibile/, response.body)
    assert_no_match(/segreta/, response.body)
  end

  test "soggetti produttori, conservatori e progetti non pubblicati" do
    creator   = create_creator('Produttore segreto', published: false)
    custodian = create_custodian('Conservatore segreto', published: false)
    project   = create_project('Progetto segreto', published: false)
    assert_missing "/creators/#{creator.id}", "/custodians/#{custodian.id}", "/projects/#{project.id}",
                   "/groups/#{@group.id}/projects/#{project.id}"
    ['', "/groups/#{@group.id}"].each do |prefix|
      %w[creators custodians projects].each do |section|
        get "#{prefix}/#{section}"
        assert_response :success
        assert_no_match(/segreto/, response.body, "#{prefix}/#{section}")
      end
    end
  end

  # scelta esistente: il nome è un dato del complesso, la scheda no
  test "le schede collegate non pubblicate compaiono solo con il nome, senza collegamento" do
    creator   = create_creator('Produttore segreto', published: false)
    custodian = create_custodian('Conservatore segreto', published: false)
    project   = create_project('Progetto segreto', published: false)
    RelCreatorFond.create!(fond_id: @public.id, creator_id: creator.id)
    RelCustodianFond.create!(fond_id: @public.id, custodian_id: custodian.id)
    RelProjectFond.create!(fond_id: @public.id, project_id: project.id)
    get "/fonds/#{@public.id}"
    assert_response :success
    assert_select '#fonds-wrapper li', text: /Produttore segreto/
    assert_select '#fonds-wrapper li a', text: /segreto/, count: 0
  end

  test "i complessi collegati non visibili non compaiono nelle altre schede" do
    creator = create_creator('Produttore')
    [@public, @hidden, @trash, @child].each { |f| RelCreatorFond.create!(fond_id: f.id, creator_id: creator.id) }
    get "/creators/#{creator.id}"
    assert_response :success
    assert_select 'main a', text: /Fondo pubblico/
    assert_no_match(/nascosto|cestinato/, response.body)

    form = DocumentForm.create!(name: 'Profilo', group_id: @group.id)
    [@public, @hidden].each { |f| RelFondDocumentForm.create!(fond_id: f.id, document_form_id: form.id) }
    get "/document_forms/#{form.id}"
    assert_select 'main a', text: /Fondo pubblico/
    assert_no_match(/nascosto/, response.body)
  end

  test "conservatore senza sedi: i complessi conservati si vedono; sede senza tipologia" do
    custodian = create_custodian('Conservatore')
    series = create_fond('Serie conservata', parent: @public) # senza tipologia: andava in errore
    [@public, series].each { |f| RelCustodianFond.create!(fond_id: f.id, custodian_id: custodian.id) }
    get "/custodians/#{custodian.id}"
    assert_response :success
    assert_select 'main a', text: /Fondo pubblico/
    assert_select 'main a', text: /Serie conservata/
    CustodianBuilding.create!(custodian_id: custodian.id, name: 'Sede', city: 'Lucca')
    get "/custodians/#{custodian.id}"
    assert_response :success
    assert_select 'main', text: /Lucca/
  end

  test "sotto un gruppo si vedono solo le sue schede" do
    foreign = create_fond('Fondo di B', group: @other)
    assert_missing "/groups/#{@group.id}/fonds/#{foreign.id}"
    get "/groups/#{@group.id}/fonds"
    assert_no_match(/Fondo di B/, response.body)
    get "/groups/#{@other.id}/fonds/#{foreign.id}"
    assert_response :success
  end

  test "oggetti digitali: solo quelli pubblicati" do
    unit = create_unit(@public, 'Unità con immagini')
    [['Immagine visibile', true], ['Immagine segreta', false]].each_with_index do |(title, published), i|
      DigitalObject.insert_all([{ attachable_type: 'Unit', attachable_id: unit.id, position: i + 1, title: title,
                                  published: published, access_token: "token#{i}", asset_file_name: 'a.jpg',
                                  asset_content_type: 'image/jpeg', group_id: @group.id,
                                  created_at: Time.now, updated_at: Time.now }])
    end
    get "/fonds/#{@public.id}/units/#{unit.id}"
    assert_response :success
    assert_match(/token0/, response.body)
    assert_no_match(/token1|Immagine segreta/, response.body)
    assert_select '#zoom-viewer', 0 # server IIIF non configurato

    original = Settings.iiif_server_url
    Settings.iiif_server_url = 'https://iiif.example.it/iiif/2/'
    get "/fonds/#{@public.id}/units/#{unit.id}"
    images = JSON.parse(css_select('#zoom-viewer').first['data-images'])
    assert_equal ['https://iiif.example.it/iiif/2/digital_objects%2ftoken0%2foriginal.jpg/info.json'], images.map { |i| i['iiif'] }
    assert_select '#zoom-viewer button[data-zoom-action=next]', 0
  ensure
    Settings.iiif_server_url = original
  end
end
