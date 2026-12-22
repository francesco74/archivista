class Project < ActiveRecord::Base

  # Associations

  has_many  :project_urls, :dependent => :destroy
  has_many  :project_managers, :dependent => :destroy
  has_many  :project_stakeholders, :dependent => :destroy

  # Many-to-many associations (rel)

  has_many :rel_project_fonds, :dependent => :destroy, :autosave => true
  has_many :fonds, -> { where(published: 1).order("fonds.name").includes(:preferred_event) }, :through => :rel_project_fonds

  # Virtual attributes
  alias_attribute :display_name, :name

  def display_date
    if start_year == end_year
      "#{start_year.to_s}"
    else
      "#{start_year.to_s}-#{end_year.to_s}"
    end
  end

end

