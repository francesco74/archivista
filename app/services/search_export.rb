require 'csv'

# Risultati della ricerca come CSV: separatore ";" e BOM, così Excel e LibreOffice in italiano lo
# aprono direttamente con gli accenti giusti.
class SearchExport
  HEADERS = ["Tipo", "Titolo / denominazione", "Estremi cronologici", "Segnatura", "Complesso archivistico", "Indirizzo"].freeze

  def initialize(controller, records)
    @view, @records = controller.helpers, records
  end

  def to_csv
    preload
    "\uFEFF" + CSV.generate(:col_sep => ";", :row_sep => "\r\n") do |csv|
      csv << HEADERS
      @records.each { |record| csv << row(record).map { |value| safe(value) } }
    end
  end

  private

  def row(record)
    unit = record.is_a?(Unit)
    [I18n.t(record.class.name.downcase), unit ? record.formatted_title : @view.record_title(record), @view.record_dates(record),
     (record.reference_number if unit), path(record), @view.public_site_url + @view.record_path(record)]
  end

  # Un testo che comincia con = + - @ sarebbe eseguito come formula dal foglio di calcolo
  def safe(value)
    text = value.to_s.squish
    text.match?(/\A[=+\-@]/) ? "'#{text}" : text
  end

  def preload
    @records.group_by(&:class).each do |type, records|
      associations = %i[preferred_event preferred_name].select { |name| type.reflect_on_association(name) }
      associations << :fond if type == Unit
      ActiveRecord::Associations::Preloader.new(:records => records, :associations => associations).call if associations.any?
    end
    fonds  = @records.filter_map { |record| record.is_a?(Unit) ? record.fond : (record if record.is_a?(Fond)) }
    @names = Fond.where(:id => fonds.flat_map(&:path_ids).uniq).pluck(:id, :name).to_h
  end

  # Unità: tutti i livelli; complesso: quelli superiori
  def path(record)
    ids = record.is_a?(Unit) ? record.fond&.path_ids : (record.ancestor_ids if record.is_a?(Fond))
    Array(ids).map { |id| @names[id] }.compact.join(" / ")
  end
end
