class DocumentFormsController < ApplicationController
  extend GroupSupport

  layout "two_columns"

  def index
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @document_forms = DocumentForm.page(params['page']).accessible_by(current_ability, :read).order("name")
  end

  def show
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @document_form = DocumentForm.accessible_by(current_ability, :read).find(params[:id])		
  end

end

