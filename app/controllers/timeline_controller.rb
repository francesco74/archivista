# Linea del tempo: quante unità ci sono per secolo, decennio e anno. I conteggi usano lo stesso
# indice e gli stessi filtri della ricerca, a cui portano i collegamenti.
class TimelineController < ApplicationController
  extend GroupSupport
  include SearchPeriods

  FIRST_YEAR = 1000 # prima, un'unica riga: poche schede, e spesso date da correggere

  def index
    current_group_identifier_set(params[:group_id])
    return redirect_to(current_context_searchunavailable_url) unless isSearchAvailable?
    @group = SiteController.get_group_from_params(params, :group_id)
    @fond_choices = Fond.roots.accessible_by(current_ability, :read).order(:name).pluck(:id, :name)
    id = Integer(params[:fond_id].to_s, 10) rescue nil
    @fond = find_public_fond(id, "id, name, ancestry") if id

    @period = valid_period(prv_period(params[:period]))
    @rows = periods(@period).map { |period| [period, count(period)] }.reject { |_, found| found.zero? }
    @undated = count(nil) if @period.nil?
  rescue ThinkingSphinx::SphinxError => e
    logger.warn "Linea del tempo non disponibile: #{e.class}: #{e.message}"
    @rows = nil
  end

  private

  # Si apre un secolo (i suoi decenni) o un decennio (i suoi anni)
  def valid_period(period)
    return unless period && period.first >= FIRST_YEAR
    length = period.last - period.first + 1
    period if [10, 100].include?(length) && (period.first % length).zero?
  end

  def periods(period)
    if period.nil?
      last = Date.current.year / 100
      return [[1, FIRST_YEAR - 1]] + (FIRST_YEAR / 100..last).map { |century| [century * 100, century * 100 + 99] }
    end
    step = (period.last - period.first + 1) / 10
    (period.first..period.last).step(step).map { |year| [year, year + step - 1] }
  end

  # nil: le unità senza data
  def count(period)
    with = period ? prv_period_filter(period) : { :start_year => 0 }
    with[:fond_ids] = [@fond.id] if @fond
    group_id = TimelineController.get_group_id_from_params(params, :group_id)
    with[:group_id] = group_id.to_i if group_id != -1
    Unit.search_count("", :with => with)
  end
end
