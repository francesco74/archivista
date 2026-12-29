require 'test_helper'

# Le pagine pubbliche si aprono, con e senza gruppo, e mostrano i dati delle schede.
class PagesTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A', credits: 'Crediti del gruppo')
    @fond  = create_fond('Fondo A', description: 'Carte del *notaio*', fond_type: 'fondo')
    @unit  = create_unit(@fond, 'Registro A', content: 'Atti del 1850', reference_number: 'Busta 1')
    @creator = create_creator('Comune di prova', history: 'Storia del comune')
    @custodian = create_custodian('Archivio di prova')
    @project = create_project('Progetto A')
    @institution = Institution.create!(name: 'Istituzione A', group_id: @group.id)
    @form = DocumentForm.create!(name: 'Profilo A', group_id: @group.id)
  end

  def records
    { 'creators' => [@creator, 'Comune di prova'], 'custodians' => [@custodian, 'Archivio di prova'],
      'projects' => [@project, 'Progetto A'], 'institutions' => [@institution, 'Istituzione A'],
      'document_forms' => [@form, 'Profilo A'], 'fonds' => [@fond, 'Fondo A'] }
  end

  test "home e crediti, con e senza gruppo" do
    ['/', '/credits', '/groups', "/groups/#{@group.id}", '/groups/gruppo-a', "/groups/#{@group.id}/credits"].each do |path|
      get path
      assert_response :success, path
      assert_select 'header#site-header'
      assert_select 'main#content'
    end
    assert_select 'main', text: /Crediti del gruppo/
  end

  test "crediti del software e dell'archivio: nomi distinti e gruppo conservato" do
    @group.update!(site_caption: 'Archivio del gruppo')
    footer = '.it-footer-small-prints a[href=?]'

    get "/groups/#{@group.id}"
    assert_select footer, "/credits?group_id=#{@group.id}", text: 'Crediti del software'
    assert_select footer, "/groups/#{@group.id}/credits", text: "Crediti dell'archivio"

    # anche con il nome breve al posto del numero
    [@group.id, @group.short_name].each do |id|
      get "/credits?group_id=#{id}"
      assert_response :success
      assert_select 'main h1', text: 'Crediti del software'
      assert_select '.it-header-center-wrapper .it-brand-title', text: 'Archivio del gruppo'
      assert_select '#main-menu a[href=?]', "/groups/#{id}/fonds"
      assert_select 'link[rel=canonical][href$=?]', '/credits'
    end

    assert_select 'main', text: /Versione 4: Rete Documentaria Lucchese/
    assert_select 'main li', text: /Bernardino Pasinelli/

    get "/groups/#{@group.id}/credits"
    assert_select 'main h1', text: "Crediti dell'archivio"
  end

  test "crediti: etichetta scelta dal gruppo, gruppo senza crediti, pagina generale" do
    @group.update!(credits_link_caption: 'Chi ha curato gli inventari')
    get "/groups/#{@group.id}"
    assert_select '.it-footer-small-prints a', text: 'Chi ha curato gli inventari'

    @group.update!(credits: '')
    get "/groups/#{@group.id}"
    assert_select '.it-footer-small-prints a', count: 1, text: 'Crediti del software'

    ['/credits', '/credits?group_id=inesistente'].each do |path|
      get path
      assert_response :success, path
      assert_select '#main-menu a[href=?]', '/fonds'
      assert_select '.it-footer-small-prints a[href=?]', '/credits'
    end
  end

  test "elenchi e schede di ogni sezione, con e senza gruppo" do
    ['', "/groups/#{@group.id}"].each do |prefix|
      records.each do |section, (record, name)|
        get "#{prefix}/#{section}"
        assert_response :success, "#{prefix}/#{section}"
        assert_select 'main a[href=?]', "#{prefix}/#{section}/#{record.id}", text: name
        get "#{prefix}/#{section}/#{record.id}"
        assert_response :success, "#{prefix}/#{section}/#{record.id}"
        assert_select 'main h1', text: /#{name}/
        assert_select 'title', text: /#{name}/
      end
    end
  end

  test "scheda dell'unità, elenco delle unità e versioni caricate dall'albero (pjax)" do
    path = "/fonds/#{@fond.id}/units/#{@unit.id}"
    get path
    assert_response :success
    assert_select 'h1', text: /Registro A/
    assert_select '#units-wrapper', text: /Atti del 1850/
    assert_select '#units-list a.load-unit[href=?]', path

    get "/fonds/#{@fond.id}/units"
    assert_redirected_to path

    [path, "/fonds/#{@fond.id}/units", "/fonds/#{@fond.id}"].each do |url|
      get url, headers: { 'X-PJAX' => 'true' }
      assert_response :success, url
      assert_select 'header#site-header', 0
    end
  end

  test "complesso senza unità" do
    empty = create_fond('Fondo vuoto')
    get "/fonds/#{empty.id}/units"
    assert_response :success
    assert_select 'main', text: /Non sono presenti unità/
  end

  test "la formattazione Textile diventa HTML, gli script no" do
    @fond.update!(description: 'Carte del *notaio* <script>alert(1)</script>')
    get "/fonds/#{@fond.id}"
    assert_select '#fonds-wrapper strong', text: 'notaio'
    assert_select '#fonds-wrapper script', 0
  end

  test "indirizzi inesistenti" do
    ["/fonds/999999", "/creators/999999", "/groups/999999", "/fonds/#{@fond.id}/units/999999"].each do |path|
      get path
      assert_response :not_found, path
    end
  end

  test "l'intestazione usa i dati scritti da Archimista in Sito pubblico" do
    SiteSetting.insert_all([{ owner_name: 'Ente di prova', tagline: 'Sottotitolo', created_at: Time.now, updated_at: Time.now }])
    get '/'
    assert_select '#site-header', text: /Ente di prova/
    assert_select '#site-header .it-brand-tagline', text: 'Sottotitolo'
  end

  test "come citare: dal generale al particolare, solo ciò che è pubblico" do
    serie  = create_fond('Serie notarile', parent: @fond)
    RelCustodianFond.create!(fond_id: @fond.id, custodian_id: @custodian.id)
    RelCustodianFond.create!(fond_id: @fond.id, custodian_id: create_custodian('Ente segreto', published: false).id)
    parent = create_unit(serie, 'Filza')
    unit   = create_unit(serie, 'Lettera <b>', reference_number: 'b. 12', ancestry: parent.id.to_s, ancestry_depth: 1)
    given  = create_unit(serie, 'Attribuito', given_title: true)
    cited  = ->(path) { get(path); assert_response(:success, path); css_select('#citation-text').text }

    text = cited.("/groups/#{@group.id}/fonds/#{serie.id}/units/#{unit.id}")
    assert text.start_with?('Archivio di prova, Fondo A, Serie notarile, b. 12, «Filza», «Lettera <b>», s.d., in ArchiVista'), text
    assert_includes text, "http://www.example.com/fonds/#{serie.id}/units/#{unit.id} (consultato il "
    assert_includes cited.("/fonds/#{serie.id}/units/#{given.id}"), 'Serie notarile, [Attribuito], s.d.'
    assert cited.("/fonds/#{serie.id}").start_with?('Archivio di prova, Fondo A, Serie notarile, s.d., in')
    records.except('fonds').each { |section, (record, name)| assert cited.("/#{section}/#{record.id}").start_with?("#{name}, scheda di "), section }
    assert_select '#citation-copy'
  end

  test "citazione e link alla risorsa usano l'indirizzo pubblico, non quello da cui si guarda la pagina" do
    unit = create_unit(@fond, '"Titolo tra virgolette"')
    original = Settings.site_url
    Settings.site_url = 'https://archivio.example.it/'
    host! '10.0.0.4:3000'
    [["/fonds/#{@fond.id}/units/#{unit.id}"] * 2, ["/fonds/#{@fond.id}"] * 2,
     ["/groups/#{@group.id}/fonds/#{@fond.id}/units/#{unit.id}", "/fonds/#{@fond.id}/units/#{unit.id}"]].each do |path, cited|
      get path
      assert_response :success, path
      assert_includes css_select('#citation-text').text, "https://archivio.example.it#{cited} (consultato il "
      assert_select "#permalink a[href='https://archivio.example.it#{path}']", 1, path
      assert_no_match '10.0.0.4', css_select('#citation-text, #permalink').to_s
    end
    get "/fonds/#{@fond.id}/units/#{unit.id}"
    assert_no_match '«', css_select('#citation-text').text
  ensure
    Settings.site_url = original
  end
end
