require 'test_helper'

# Motori di ricerca: un solo indirizzo per scheda, descrizione, dati strutturati, mappa del sito.
class SeoTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @fond  = create_fond('Fondo A', description: 'Carte del *notaio* & figli')
    @unit  = create_unit(@fond, 'Registro </script> "A"', content: 'Atti del 1850', reference_number: 'Busta 1')
    @hidden = create_fond('Nascosto', published: false)
    @child  = create_fond('Sotto nascosto', parent: @hidden)
    @secret = create_unit(@child, 'Unità sotto nascosto')
    @unpublished = create_unit(@fond, 'Non pubblicata', published: false)
  end

  def json_ld
    JSON.parse(css_select('head script[type="application/ld+json"]').first.text)
  end

  test "la scheda ha lo stesso indirizzo principale con e senza gruppo" do
    { "/fonds/#{@fond.id}" => 'Carte del notaio & figli', "/fonds/#{@fond.id}/units/#{@unit.id}" => 'Atti del 1850' }.each do |path, text|
      [path, "/groups/#{@group.id}#{path}", "#{path}?x=1"].each do |url|
        get url
        assert_response :success
        assert_select 'link[rel=canonical][href=?]', "http://www.example.com#{path}", 1
        assert_select 'meta[name=description][content=?]', text
        assert_select 'title', 1
      end
    end
  end

  test "elenchi: resta il numero di pagina, non gli altri parametri" do
    get '/fonds', params: { page: 2, utm_source: 'x' }
    assert_select 'link[rel=canonical][href=?]', 'http://www.example.com/fonds?page=2'
    get "/groups/#{@group.id}/fonds"
    assert_select 'link[rel=canonical][href=?]', "http://www.example.com/groups/#{@group.id}/fonds"
  end

  test "dati strutturati validi anche con caratteri speciali" do
    custodian = create_custodian('Archivio di prova')
    RelCustodianFond.create!(fond_id: @fond.id, custodian_id: custodian.id)
    get "/fonds/#{@fond.id}/units/#{@unit.id}"
    data = json_ld
    assert_equal ['ArchiveComponent', 'Registro </script> "A"', 'Busta 1'], data.values_at('@type', 'name', 'identifier')
    assert_equal 'Fondo A', data['isPartOf']['name']
    assert_equal ['Archivio di prova'], data['holdingArchive'].map { |c| c['name'] }
    get "/custodians/#{custodian.id}"
    assert_equal 'ArchiveOrganization', json_ld['@type']
    get "/creators/#{create_creator('Comune').id}"
    assert_equal 'Organization', json_ld['@type']
  end

  test "la ricerca non si indicizza" do
    get '/search'
    assert_select 'meta[name=robots][content^=noindex]'
    assert_select 'link[rel=canonical]', 0
  end

  test "mappa del sito: solo ciò che è visibile" do
    get '/robots.txt'
    assert_response :success
    assert_equal 'text/plain', response.media_type
    assert_includes response.body, 'Sitemap: http://www.example.com/sitemap.xml'

    get '/sitemap.xml'
    assert_response :success
    assert_equal 'application/xml', response.media_type
    maps = Nokogiri::XML(response.body).css('loc').map(&:text)
    assert_includes maps, 'http://www.example.com/sitemaps/units-1.xml'
    assert_not_includes maps, 'http://www.example.com/sitemaps/creators-1.xml'

    urls = maps.flat_map do |map|
      get map
      assert_response :success, map
      Nokogiri::XML(response.body).css('loc').map(&:text)
    end
    assert_equal ["http://www.example.com/fonds/#{@fond.id}", "http://www.example.com/fonds/#{@fond.id}/units/#{@unit.id}"], urls.sort
    urls.each { |url| get url; assert_response :success, url }
  end

  test "mappa del sito: sezioni e pagine inesistenti" do
    %w[/sitemaps/users-1.xml /sitemaps/units-99.xml].each { |path| get path; assert_response :not_found, path }
  end

  test "indirizzo pubblico dalla configurazione" do
    original = Settings.site_url
    Settings.site_url = 'https://archivio.example.it/'
    get '/fonds'
    assert_select 'link[rel=canonical][href=?]', 'https://archivio.example.it/fonds'
  ensure
    Settings.site_url = original
  end
end
