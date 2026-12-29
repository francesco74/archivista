# Periodi di anni nella ricerca e nella linea del tempo ("1850-1859").
module SearchPeriods
  extend ActiveSupport::Concern

  private

  # [1850, 1859], o nil se il testo non è un periodo
  def prv_period(value)
    from, to = value.to_s.match(/\A(\d{1,4})-(\d{1,4})\z/)&.captures&.map(&:to_i)
    [from, to] if from && from.positive? && from <= to
  end

  # Schede che coprono anche solo in parte il periodo; senza data l'anno è 0 e restano fuori
  def prv_period_filter(period)
    { :start_year => 1..period.last, :end_year => period.first..9999 }
  end
end
