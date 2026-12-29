# avvio automatico di ThinkingSphinx
# Thinking Sphinx 5 carica la sua parte ActiveRecord solo quando ActiveRecord::Base è
# caricato: l'indicizzazione si fa quindi a inizializzazione completata.
# Nei test l'indice lo avvia chi ne ha bisogno (test/integration/search_test.rb).
unless Rails.rake? || Rails.env.test?
  Rails.application.config.after_initialize do
    ActiveRecord::Base
    Archiweb::Application.load_tasks
    refresher = SearchIndexRefresher.new
    Rake::Task['ts:stop'].invoke
    Rake::Task['ts:rebuild'].invoke
    refresher.start
  end
end
