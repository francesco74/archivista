require 'test_helper'

# Ricerca vera, con Manticore: l'indicizzatore legge il database da fuori, quindi qui i dati
# si scrivono davvero (niente transazione) e si tolgono alla fine.
class SearchTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false

  TABLES = [Group, Fond, Unit, Creator, CreatorName, Custodian, CustodianName].freeze

  setup do
    TABLES.each(&:delete_all)
    @group = create_group('Gruppo A')
    @other = create_group('Gruppo B')
    @fond  = create_fond('Archivio notarile', description: 'Protocolli e filze')
    @b     = create_fond('Archivio del catasto', group: @other)
    hidden = create_fond('Archivio notarile nascosto', published: false)
    child  = create_fond('Serie notarile sotto nascosto', parent: hidden)
    @unit  = create_unit(@fond, 'Testamenti città', content: 'Rogiti notarile', reference_number: 'Busta 77')
    create_unit(@fond, 'Unità notarile segreta', published: false)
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

  test "ricerca ferma: la pagina si apre lo stesso" do
    ThinkingSphinx::Test.stop
    get '/search', params: { q: 'notarile' }
    assert_response :success
  end
end
