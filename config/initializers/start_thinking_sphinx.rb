# avvio automatico di ThinkingSphinx
# Thinking Sphinx 5 carica la sua parte ActiveRecord solo quando ActiveRecord::Base è
# caricato: l'indicizzazione si fa quindi a inizializzazione completata.
unless Rails.rake?
  Rails.application.config.after_initialize do
    ActiveRecord::Base
    Archiweb::Application.load_tasks
    Rake::Task['ts:stop'].invoke
    Rake::Task['ts:rebuild'].invoke
  end
end
