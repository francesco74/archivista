# Tiene aggiornato l'indice della ricerca e della linea del tempo mentre il sito è in funzione: prima
# le modifiche fatte in Archimista si vedevano solo al riavvio.
#
# Ogni SEARCH_REFRESH_SECONDS guarda se la cronologia di Archimista (record_changes) ha voci nuove e
# in quel caso ricostruisce l'indice accanto a quello in uso, che Manticore sostituisce alla fine
# (indexer --rotate): la ricerca non si interrompe. Una volta all'ora lo ricostruisce comunque, per le
# modifiche che non passano dalla cronologia.
class SearchIndexRefresher
  DEFAULT_SECONDS = 120
  FULL_REFRESH    = 3600

  # Secondi tra un controllo e l'altro; 0 = mai (solo all'avvio)
  def self.interval
    value = Integer(ENV['SEARCH_REFRESH_SECONDS'].to_s, 10, :exception => false) || DEFAULT_SECONDS
    value.positive? ? [value, 30].max : 0
  end

  # Va creato prima di costruire l'indice: ciò che cambia nel frattempo si riprende al primo controllo
  def initialize
    @seen = last_change
    @refreshed_at = now
  end

  def start
    seconds = self.class.interval
    return if seconds.zero?
    Thread.new do
      Thread.current.name = 'search-index-refresher'
      loop do
        sleep seconds
        refresh_if_needed
      end
    end
  end

  def refresh_if_needed
    change = last_change
    return false if change == @seen && now - @refreshed_at < FULL_REFRESH
    rebuild
    @seen = change
    @refreshed_at = now
    true
  rescue StandardError => e
    # resta l'indice di prima; si riprova al prossimo controllo
    Rails.logger.warn "Indice della ricerca non aggiornato: #{e.class}: #{e.message.to_s[0, 300]}"
    false
  end

  private

  def rebuild
    ThinkingSphinx::Configuration.instance.controller.index(:verbose => false)
  end

  # nil se il database è di un Archimista senza cronologia (prima della 4.1)
  def last_change
    ActiveRecord::Base.connection_pool.with_connection do |connection|
      connection.select_value("SELECT MAX(id) FROM record_changes") if connection.table_exists?('record_changes')
    end
  rescue ActiveRecord::ActiveRecordError
    @seen
  end

  def now
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
