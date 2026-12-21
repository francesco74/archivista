# Testo dei campi indicizzati in "reference", "notes" e "sc2" (vedi app/indices/main_index.rb),
# usato per l'estratto dei risultati quando i termini non compaiono nella descrizione
# principale: così si vede dove è stato trovato il termine.
module SearchText
  extend ActiveSupport::Concern

  class_methods do
    # search_text_from :abstract, :history, creator_names: %i[name first_name]
    def search_text_from(*columns, **associations)
      define_method(:search_extra_text) do
        values = columns.map { |column| self[column] }
        associations.each do |association, fields|
          Array(public_send(association)).each do |record|
            values.concat(Array(fields).map { |field| record[field] })
          end
        end
        values.map(&:to_s).reject(&:blank?).join(" \u2014 ")
      end
    end
  end
end
