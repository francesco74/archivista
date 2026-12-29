# Mappa del sito e robots.txt per i motori di ricerca. Solo schede visibili al pubblico, con il
# loro indirizzo principale (senza gruppo).
class SitemapsController < ApplicationController
  PER_PAGE = 20_000 # il limite del formato è 50.000 indirizzi o 50 MB per file

  SECTIONS = %w[fonds units creators custodians institutions document_forms projects].freeze

  def index
    @pages = SECTIONS.flat_map do |section|
      (1..(entries(section).count / PER_PAGE.to_f).ceil).map { |page| [section, page] }
    end
    cached
    render :formats => [:xml]
  end

  def show
    raise ActiveRecord::RecordNotFound unless SECTIONS.include?(params[:section])
    page = params[:page].to_i
    columns = params[:section] == "units" ? %i[id updated_at fond_id] : %i[id updated_at]
    @section = params[:section]
    @entries = entries(@section).order(:id).limit(PER_PAGE).offset((page - 1) * PER_PAGE).pluck(*columns)
    raise ActiveRecord::RecordNotFound if @entries.empty?
    cached
    render :formats => [:xml]
  end

  def robots
    cached
    render :plain => <<~TXT
      # Schede ed elenchi sono indicizzabili; la ricerca genera pagine senza fine.
      User-agent: *
      Disallow: /search
      Disallow: /groups/*/search
      Disallow: /*/tree.json

      Sitemap: #{public_site_url}/sitemap.xml
    TXT
  end

  private

  def cached
    expires_in 6.hours, :public => true
  end

  def entries(section)
    case section
    when "fonds" then Fond.where(:id => visible_fond_ids)
    when "units" then Unit.where(:published => true, :fond_id => visible_fond_ids)
    else section.classify.constantize.accessible_by(current_ability, :read)
    end
  end

  # Come find_public_fond, per tutti i complessi insieme
  def visible_fond_ids
    @visible_fond_ids ||= begin
      hidden = Fond.where("published = 0 OR trashed = 1").pluck(:id).to_set
      Fond.accessible_by(current_ability, :read).pluck(:id, :ancestry).filter_map do |id, ancestry|
        id if ancestry.to_s.split("/").none? { |ancestor| hidden.include?(ancestor.to_i) }
      end
    end
  end
end
