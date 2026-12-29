# "Come citare": la citazione archivistica della scheda, dal generale al particolare.
module CitationHelper
  RECORD_KINDS = { "Creator" => "soggetto produttore", "Custodian" => "soggetto conservatore", "Institution" => "profilo istituzionale",
                   "DocumentForm" => "profilo documentario", "Project" => "progetto" }.freeze

  # Archivio di Stato di Lucca, Fondo, Serie, b. 12, «Titolo», 1820-1830, in ArchiVista, Rete..., https://... (consultato il ...)
  def citation(record)
    site = [site_name, header_owner_name].reject(&:blank?).uniq.join(", ")
    parts = record.is_a?(Fond) || record.is_a?(Unit) ? archival_citation(record) : [record_title(record), "scheda di #{RECORD_KINDS[record.class.name]}"]
    "#{parts.reject(&:blank?).map { |part| part.to_s.squish }.join(', ')}, in #{site}, #{public_site_url}#{record_path(record)} " \
      "(consultato il #{l(Date.current, :format => :long)})"
  end

  def citation_box(record)
    render(:partial => "shared/citation", :locals => { :text => citation(record) })
  end

  private

  def archival_citation(record)
    fond   = record.is_a?(Unit) ? Fond.select(:id, :ancestry).find(record.fond_id) : record
    levels = fond.path_items.map { |level| level.name.to_s.strip }
    holders = fond.root.custodians.select { |custodian| custodian.published && custodian.preferred_name }.map(&:display_name)
    date   = record_dates(record) || "s.d."
    return [holders.join("; "), *levels, date] if record.is_a?(Fond)
    # di una sottounità anche il fascicolo che la contiene
    parents = Unit.where(:id => record.ancestor_ids, :published => true).order(:ancestry_depth).map { |unit| quoted_title(unit) }
    [holders.join("; "), *levels, record.reference_number, *parents, quoted_title(record), date]
  end

  # tra parentesi quadre il titolo attribuito, tra virgolette quello originale
  def quoted_title(unit)
    return "[senza titolo]" if unit.title.blank?
    # molti titoli originali sono già scritti tra virgolette
    unit.given_title? || unit.title.strip.match?(/\A["“«]/) ? unit.formatted_title : "«#{unit.title.squish}»"
  end
end
