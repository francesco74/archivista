class UnitsController < ApplicationController
# Upgrade 2.0.0 inizio
  extend GroupSupport
# Upgrade 2.0.0 fine

  def index
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @fond = find_public_fond(params[:fond_id], "id, name, ancestry, group_id, published, trashed")
    @units = @fond.units.list
    @sequence_numbers = Unit.display_sequence_numbers_of(@fond.root)

    if pjax_request?
      render :list, :layout => false
    else
      if @units.size.zero?
        render "units/list", :layout => "treeview"
      else
        redirect_to current_context_fond_unit_path(@fond, @units.first)
      end
    end
  end

  # OPTIMIZE: forse la route potrebbe essere non nested => units/:id
  def show
    # Prima si caricava l'unità senza controlli: con l'URL diretto si apriva anche
    # un'unità non pubblicata o di un complesso non pubblicato.
    @fond = find_public_fond(params[:fond_id], "id, name, ancestry, group_id, published, trashed")
    @unit = @fond.units.find(params[:id])

    if pjax_request?
      render :layout => false
    else
      current_group_identifier_set(params[:group_id])
      @group = SiteController.get_group_from_params(params, :group_id)

      @units = @fond.units.list
      @sequence_numbers = Unit.display_sequence_numbers_of(@fond.root)
      render :layout => "treeview"
    end
  end

  def list
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    @fond = find_public_fond(params[:fond_id], "id, name, ancestry, group_id, published, trashed")
   @units = @fond.units.list
    @sequence_numbers = Unit.display_sequence_numbers_of(@fond.root)
    render :layout => false
  end
end