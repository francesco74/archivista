class FondsController < ApplicationController
  extend GroupSupport

  def index
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @fonds = Fond.page(params['page']).roots.accessible_by(current_ability, :read).includes(:preferred_event).order("name")
    render :layout => "two_columns"
  end

  def show
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @fond = find_public_fond(params[:id])
    @units = @fond.units.list

    if pjax_request?
      render :layout => false
    else
      render :layout => "treeview"
    end
  end

  def tree
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @fond = find_public_fond(params[:id])
    @root_fond = @fond.is_root? ? @fond : @fond.root

    @nodes = @root_fond.fast_subtree_to_jstree_hash(group_context_path_get)

    respond_to do |format|
      format.json { render :json => @nodes }
    end
  end

end

