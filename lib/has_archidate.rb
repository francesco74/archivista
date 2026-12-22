module HasArchidate

  attr_accessor  :archidate_class_name

  def has_many_archidates

    self.archidate_class_name = "#{self.name}Event"

    has_many :events,
      -> { order 'preferred DESC, order_date' },
      :class_name => archidate_class_name

    has_one :preferred_event,
      # Prima "where :preferred == true": Ruby lo valutava come where(false), cioè nessun
      # filtro (veniva preso un evento qualsiasi); Rails 6.1 rifiuta where(false).
      -> { where(:preferred => true) },
      :class_name => archidate_class_name
  end

  def archidate_class
    @archidate_class ||= archidate_class_name.constantize
  end

  def archidate_table
    @archidate_table ||= archidate_class.table_name
  end

end
