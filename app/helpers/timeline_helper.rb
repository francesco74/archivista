module TimelineHelper
  def period_label(period)
    return "prima del #{period.last + 1}" if period.first == 1
    period.first == period.last ? period.first.to_s : "#{period.first}\u2013#{period.last}"
  end

  # Le unità del periodo, nella ricerca
  def period_search_path(period)
    options = { :period => period.join("-"), :scope => "unit", :sort => "order_date" }
    options[:fond_id] = @fond.id if @fond
    current_context_search_path(options)
  end

  def timeline_period_path(period)
    current_context_timeline_path({ :period => period&.join("-"), :fond_id => @fond&.id }.compact)
  end
end
