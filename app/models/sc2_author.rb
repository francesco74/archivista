class Sc2Author < ActiveRecord::Base
  belongs_to :unit

  has_many :sc2_attribution_reasons
end
