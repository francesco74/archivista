class Ability
  include CanCan::Ability

  def initialize(current_user)
    if current_user.group_id.nil?
      can :read, Fond, :trashed => false, :published => true
      can :read, [Project, DigitalObject, Creator, Custodian], :published => true
      can :read, [Source, Institution, DocumentForm, Editor]
    else
      can :read, Fond, :trashed => false, :group_id => current_user.group_id, :published => true
      can :read, [Project, DigitalObject, Creator, Custodian], :group_id => current_user.group_id,  :published => true
      # Project non va ripetuto qui: senza "published" si aprivano anche i progetti non pubblicati
      can :read, [Source, Institution, DocumentForm, Editor], :group_id => current_user.group_id
    end
  end
end
