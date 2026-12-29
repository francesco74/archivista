require 'test_helper'

# Ricerca vera, con Manticore: l'indicizzatore legge il database da fuori, quindi qui i dati
# si scrivono davvero (niente transazione) e si tolgono alla fine.
class SearchTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false

  TABLES = [Group, Fond, Unit, UnitEvent, Creator, CreatorName, Custodian, CustodianName].freeze

  setup do
    TABLES.each(&:delete_all)
    @group = create_group('Gruppo A')
    @other = create_group('Gruppo B')
    @fond  = create_fond('Archivio notarile', description: 'Protocolli e filze')
    @b     = create_fond('Archivio del catasto', group: @other)
    hidden = create_fond('Archivio notarile nascosto', published: false)
    child  = create_fond('Serie notarile sotto nascosto', parent: hidden)
    @unit  = create_unit(@fond, 'Testamenti città', content: 'Rogiti notarile', reference_number: 'Busta 77')
    secret = create_unit(@fond, 'Unità notarile segreta', published: false)
    @formula = create_unit(@fond, '=1+1; "prova"', reference_number: '-5')
    dated(@unit, 1795, 1812)
    dated(@formula, 1850, 1850)
    dated(secret, 1850, 1850)
    create_unit(child, 'Unità notarile sotto nascosto')
    create_creator('Collegio notarile')
    create_creator('Notarile segreto', published: false)
    create_custodian('Conservatoria notarile')
    ThinkingSphinx::Test.init
    ThinkingSphinx::Test.start
  end

  teardown do
    ThinkingSphinx::Test.stop
    TABLES.each(&:delete_all)
  end

  test "ricerca: trova ciò che è pubblicato, mai il resto" do
    get '/search', params: { q: 'notarile' }
    assert_response :success
    body = css_select('main').to_s
    ['Archivio', 'Testamenti', 'Collegio', 'Conservatoria'].each { |word| assert_match(/#{word}/, body) }
    assert_no_match(/nascosto|segret/, body)

    # accanto al titolo c'è la data dell'unità, sotto il testo con il nome del suo campo
    assert_select '.ts-result .snippet .snippet-field', text: 'Contenuto:'
    assert_select '.ts-result .snippet .snippet-field', text: 'Descrizione:'

    # accenti, un solo campo, gruppo, complesso
    get '/search', params: { q: 'citta' }
    assert_match(/Testamenti/, css_select('main').to_s)
    get '/search', params: { q: '77', field: 'reference' }
    assert_match(/Testamenti/, css_select('main').to_s)
    get "/groups/#{@other.id}/search", params: { q: 'archivio' }
    assert_match(/catasto/, css_select('main').to_s)
    assert_no_match(/Protocolli|notarile/, css_select('main').to_s)
    get '/search', params: { q: 'archivio', fonds: [@b.id] }
    assert_match(/catasto/, css_select('main').to_s)

    # testi che non sono una ricerca valida o che tentano di uscirne: mai un errore
    ['"', 'a"b', "x' OR 1=1", '@title foo', '((', '', '*', '-'].each do |q|
      %w[all any phrase].each do |mode|
        get '/search', params: { q: q, mode: mode, root_fond_id: '1) OR (1=1', start: 'x', page: '-3' }
        assert_response :success, "#{mode}: #{q}"
      end
    end
  end

  def dated(unit, from, to)
    UnitEvent.create!(unit_id: unit.id, preferred: true, start_date_display: from.to_s, end_date_display: to.to_s,
                      start_date_from: "#{from}-01-01", start_date_to: "#{from}-12-31", end_date_from: "#{to}-01-01", end_date_to: "#{to}-12-31",
                      order_date: "#{from}0101")
  end

  test "scaricare i risultati: stessi filtri della pagina, testo sicuro per il foglio di calcolo" do
    get '/search', params: { q: 'notarile' }
    assert_select '#search-export a[href=?]', '/search/export?q=notarile'

    get '/search/export', params: { q: 'archivio notarile', mode: 'any' }
    assert_response :success
    assert_match(/text\/csv/, response.media_type)
    assert_match(/ricerca-\d{4}-\d\d-\d\d\.csv/, response.headers['Content-Disposition'])
    text = response.body.dup.force_encoding('UTF-8')
    assert text.start_with?("\uFEFFTipo;")
    assert_no_match(/nascosto|segret/, text)
    rows = CSV.parse(text.delete_prefix("\uFEFF"), col_sep: ';', headers: true)
    unit = rows.find { |row| row['Tipo'] == 'Unità' || row[1] == 'Testamenti città' }
    assert_equal ['Testamenti città', '1795 - 1812', 'Busta 77', 'Archivio notarile', "http://www.example.com/fonds/#{@fond.id}/units/#{@unit.id}"], unit.fields[1..]

    get '/search/export', params: { period: '1850-1850', scope: 'unit' }
    row = CSV.parse(response.body.dup.force_encoding('UTF-8').delete_prefix("\uFEFF"), col_sep: ';', headers: true).first
    assert_equal ["'=1+1; \"prova\"", "'-5"], [row[1], row['Segnatura']]

    get "/groups/#{@other.id}/search/export", params: { q: 'archivio' }
    assert_match(/catasto/, response.body)
    assert_no_match(/notarile/, response.body)
    ['"', '((', '', '@title x'].each do |q|
      get '/search/export', params: { q: q }
      assert_includes [200, 302], response.status, q
    end
  end

  test "le modifiche entrano nella ricerca senza riavviare, solo quando ce ne sono" do
    refresher = SearchIndexRefresher.new
    refute refresher.refresh_if_needed, 'nessuna modifica'

    @unit.events.first.update_columns(start_date_from: '1901-01-01', start_date_to: '1901-12-31', end_date_from: '1901-01-01', end_date_to: '1901-12-31')
    ActiveRecord::Base.connection.execute("INSERT INTO record_changes (item_type, item_id, event, created_at) VALUES ('Unit', #{@unit.id}, 'update', NOW())")
    assert refresher.refresh_if_needed
    found = 50.times.any? do
      sleep 0.1
      get '/timeline'
      css_select('main').text.include?('1900–1999')
    end
    assert found, "la data corretta è nella linea del tempo"
    refute refresher.refresh_if_needed

    refresher.define_singleton_method(:rebuild) { raise Riddle::CommandFailedError, 'prova' }
    ActiveRecord::Base.connection.execute("INSERT INTO record_changes (item_type, item_id, event, created_at) VALUES ('Unit', #{@unit.id}, 'update', NOW())")
    refute refresher.refresh_if_needed, 'un errore non ferma il controllo'
  ensure
    ActiveRecord::Base.connection.execute('DELETE FROM record_changes')
  end

  test "linea del tempo: periodi, conteggi uguali alla ricerca, filtri" do
    get '/timeline'
    assert_response :success
    counts = -> { css_select('.timeline tbody tr').to_h { |tr| [tr.at_css('th').text.strip, tr.css('td a').text[/\d+/].to_i] } }
    assert_equal({ '1700–1799' => 1, '1800–1899' => 2 }, counts.call)
    get css_select('.timeline td a').last['href']
    assert_response :success
    assert_select '.ts-result', 2
    assert_select '#search-period strong', '1800–1899'

    get '/timeline', params: { period: '1800-1899' }
    assert_equal({ '1800–1809' => 1, '1810–1819' => 1, '1850–1859' => 1 }, counts.call)
    get '/timeline', params: { period: '1810-1819' }
    assert_equal({ '1810' => 1, '1811' => 1, '1812' => 1 }, counts.call)
    assert_select '.timeline-path a', text: '1800–1899'

    get '/timeline', params: { fond_id: @b.id }
    assert_select '.alert-info', text: /Nessuna unità/
    get "/groups/#{@group.id}/timeline"
    assert_equal 2, counts.call['1800–1899']
    assert_select "#main-menu a[href='/groups/#{@group.id}/timeline']"
    ['x', '1800-1700', '1803-1899', '0-9999', '1800-1899) OR 1=1'].each do |period|
      get '/timeline', params: { period: period }
      assert_response :success, period
      get '/search', params: { period: period }
      assert_response :success, period
    end
    hidden = Fond.find_by(name: 'Archivio notarile nascosto')
    get '/timeline', params: { fond_id: hidden.id }
    assert_response :not_found
  end

  test "ricerca ferma: la pagina si apre lo stesso" do
    ThinkingSphinx::Test.stop
    get '/search', params: { q: 'notarile' }
    assert_response :success
    get '/search/export', params: { q: 'notarile' }
    assert_redirected_to '/search?q=notarile'
    get '/timeline'
    assert_response :success
    assert_select '.alert-info', text: /non è disponibile/
  end
end
