# Impostazioni del sito pubblico, scritte da Archimista ("Sito pubblico", solo superadmin):
# logo, ente di appartenenza e sottotitolo dell'intestazione. Qui sono solo lette.
# Il logo è servito da Archimista, come le immagini dei gruppi (GROUP_IMAGES_HOST_URL).
class SiteSetting < ActiveRecord::Base
  has_attached_file :logo,
    :styles => { :header => "128x128>" },
    :url => "#{Settings.group_images_host}/group_images/site/:access_token/:style.:extension"
  do_not_validate_attachment_file_type :logo

  def readonly?
    true
  end

  # nil se la tabella non c'è ancora (Archimista non ancora aggiornato)
  def self.current
    first
  rescue ActiveRecord::StatementInvalid
    nil
  end

  Paperclip.interpolates :access_token do |attachment, style|
    attachment.instance.access_token
  end
end
