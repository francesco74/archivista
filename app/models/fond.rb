class Fond < ActiveRecord::Base
  include SearchText
  search_text_from :abstract, :history, :arrangement_note, :related_materials, :extent, :preservation,
    :preservation_note, :access_condition, :access_condition_note, :use_condition, :use_condition_note,
    fond_identifiers: :identifier, fond_names: %i[name note]


  extend ActsAsSequence
  acts_as_sequence

  extend HasArchidate
  has_many_archidates

  include Tree

  has_ancestry :cache_depth => true

  has_many :fond_names
  has_many :other_names, -> { where(:qualifier => 'O') }, :class_name => 'FondName'

  has_many :fond_editors
  has_many :fond_identifiers
  has_many :fond_langs
  has_many :fond_owners
  has_many :fond_urls

  has_many :units, -> {where(published: 1).order("units.sequence_number") }
  has_many :descendant_units, -> {readonly}, :class_name => "Unit", :foreign_key => :root_fond_id

  def active_descendant_units_count
# Nascosti i fond non pubblicati dalla visualizzazione e gli eventuali figli di nodi non pubblicati
  not_published_parent_ids = Fond.where(:id => subtree_ids, :published => false).map(&:id)
  hidden_ids = Array.new
  not_published_parent_ids.each do |nppid|
    hidden_ids += Fond.find(nppid).subtree_ids
  end

  not_hidden_ids = Array.new
  not_hidden_ids = subtree_ids - hidden_ids
  Unit.joins(:fond).where({:fond_id => not_hidden_ids, :published => true, :fonds => {:trashed => false, :published => true}}).count("id")

  end

  def total_count_published_unit
    Unit.joins(:fond).where({:published => true, :fonds => {:id => self.id, :trashed => false, :published => true}}).count("id")
  end

  def total_count_published_unit_children
    Unit.joins(:fond).where({:published => true, :fonds => {:id => self.id, :trashed => false, :published => true}, :ancestry => nil}).count("id")
  end

  def total_count_published_unit_children2
    Unit.joins(:fond).where({:fond_id => subtree_ids, :ancestry_depth =>0, :fonds => {:trashed => false}}).count("id")
  end

def active_descendant_units_count
    Unit.joins(:fond).where({:fond_id => subtree_ids, :fonds => {:trashed => false}, :ancestry => nil}).count("id")
  end

  has_many :digital_objects, -> { order(:position) }, :as => :attachable

  has_one :first_digital_object,
    -> { where({:position => 1}) },
    :as => :attachable,
    :class_name => "DigitalObject"

  # Many-to-many associations (rel)

  has_many :rel_custodian_fonds
  has_many :custodians, :through => :rel_custodian_fonds

  has_many :rel_creator_fonds
  has_many :creators, :through => :rel_creator_fonds

  has_many :rel_project_fonds
  has_many :projects, :through => :rel_project_fonds

  has_many :rel_fond_document_forms
  has_many :document_forms, -> { order("document_forms.name") }, :through => :rel_fond_document_forms

  has_many :rel_fond_sources
  has_many :sources, :through => :rel_fond_sources

  has_many :rel_fond_headings
  has_many :headings, :through => :rel_fond_headings

  # Tra i complessi dati, quelli visibili al pubblico: pubblicati, non nel cestino e con tutti i
  # superiori pubblicati (come ApplicationController#find_public_fond). Per gli elenchi di
  # complessi collegati a un'altra scheda.
  def self.publicly_visible(fonds)
    fonds = fonds.to_a.select { |fond| fond.published && !fond.trashed }
    hidden = where(:id => fonds.flat_map(&:ancestor_ids).uniq).where("published = 0 OR trashed = 1").pluck(:id)
    fonds.reject { |fond| (fond.ancestor_ids & hidden).any? }
  end

  # Virtual attributes

  def active?
    !trashed
  end

  def display_name_with_date
    return unless name.present?
    preferred_event ? "#{h name} (#{preferred_event.full_display_date})" : name
  end

  alias_attribute :display_name, :name
  # alias_attribute vale solo per le colonne da Rails 7.2: display_name_with_date è un metodo
  def value
    display_name_with_date
  end

  # Methods

  def has_subunits?
    Unit.exists?(["root_fond_id = ? AND ancestry_depth > 0", id])
  end

  def path_items(depth=0)
    path.from_depth(depth).select("id, name, ancestry")
  end

end

