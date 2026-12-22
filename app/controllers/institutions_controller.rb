class InstitutionsController < ApplicationController
  extend GroupSupport

  layout "two_columns"

  def index
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @institutions = Institution.page(params['page']).accessible_by(current_ability, :read).order("name")
  end

  def show
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @institution = Institution.accessible_by(current_ability, :read).find(params[:id])		
  end

end

