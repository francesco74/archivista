class SiteController < ApplicationController

  extend GroupSupport

  def index
    index_action
  end

  def index_action
    @fonds_count = Fond.roots.accessible_by(current_ability, :read).count
    @creators_count = Creator.accessible_by(current_ability, :read).count
    @custodians_count = Custodian.accessible_by(current_ability, :read).count
    @projects_count = Project.accessible_by(current_ability, :read).count

    @group = SiteController.get_group_from_params(params, :id)
    if @group.nil?
      @carousel_images = GroupCarouselImage.order("group_id,position")
      @group_logo_images = nil
    else
      @carousel_images = @group.carousel_images.order("position")
      @group_logo_images = @group.logo_images.order("position")
    end
  end
end

