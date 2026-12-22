class Creator < ActiveRecord::Base
  include SearchText
  search_text_from :abstract, :residence,
    creator_identifiers: :identifier, creator_names: %i[name first_name last_name patronymic nickname note]


  extend HasArchidate
  has_many_archidates

  def is_person?
    creator_type == 'P'
  end

  def is_family?
    creator_type == 'F'
  end

  def is_corporate?
    creator_type == "C"
  end

  # Associations

  belongs_to :creator_corporate_type

  has_many :creator_names
  has_one  :preferred_name, -> { where({:qualifier => 'A', :preferred => true}) }, :class_name => 'CreatorName'
  has_many :other_names, -> { where({:preferred => false}) }, :class_name => 'CreatorName'

  has_many :creator_legal_statuses
  has_many :creator_urls
  has_many :creator_identifiers
  has_many :creator_activities
  has_many :creator_editors, -> { order(:edited_at) }

  has_many :digital_objects, -> { order(:position) }, :as => :attachable

  has_one :first_digital_object,
    -> { where({:position => 1}) },
    :as => :attachable,
    :class_name => "DigitalObject"

  # Many-to-many associations (rel)

  has_many :rel_creator_creators
  has_many :related_creators, :through => :rel_creator_creators

  has_many :inverse_rel_creator_creators, :class_name => "RelCreatorCreator", :foreign_key => "related_creator_id"
  has_many :inverse_related_creators, :through => :inverse_rel_creator_creators, :source => :creator

  has_many :rel_creator_fonds
  has_many :fonds, -> {where(published: 1).order("fonds.name").includes(:preferred_event)}, :through => :rel_creator_fonds

  has_many :rel_creator_institutions
  has_many :institutions, :through => :rel_creator_institutions

  has_many :rel_creator_sources
  has_many :sources, :through => :rel_creator_sources

  scope :list, -> { select("creators.id, creators.creator_type, creator_names.name, creators.residence, creators.updated_at").joins(:preferred_name).includes(:preferred_event) }



  # Virtual attributes

  def display_name
    preferred_name.name
  end

  def display_name_with_date
    return unless preferred_name
    preferred_event ? "#{h preferred_name.name} (#{preferred_event.full_display_date})" : preferred_name.name
  end

  def full_creator_type
    Creator.human_attribute_name(creator_type.to_sym)
  end

  # alias_attribute vale solo per le colonne da Rails 7.2. Prima puntava a name_with_preferred_date,
  # che in archivista non esiste: il metodo equivalente è display_name_with_date
  def value
    display_name_with_date
  end

end

