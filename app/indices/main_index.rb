# Indici Manticore della ricerca pubblica.
#
# Tutti gli indici hanno gli stessi campi, per cercare in tutti i campi o in uno solo
# (sintassi "@campo" di Manticore; vedi SearchController):
#   display_name  titolo / denominazione
#   content       descrizione principale
#   reference     segnature e identificativi
#   notes         altri campi descrittivi mostrati nella scheda pubblica
#   sc2           dati delle schede SC2 (solo unità)
# Si indicizzano solo campi che la scheda pubblica mostra: la ricerca non deve far trovare
# testo altrimenti non visibile.
#
# Visibilità: solo schede pubblicate, non nel cestino, e (per complessi e unità) con tutti
# i complessi superiori pubblicati, come nell'albero pubblico. Prima l'indice conteneva
# anche le schede non pubblicate, che comparivano nei risultati con titolo ed estratto.
module SearchIndexSql
  # nessun complesso tra quelli superiori (ancestry "1/5/9") non pubblicato o nel cestino
  def self.ancestors_visible(fonds_alias)
    "NOT EXISTS (SELECT 1 FROM fonds hidden_fonds WHERE (hidden_fonds.published = 0 OR hidden_fonds.trashed = 1) " \
      "AND FIND_IN_SET(hidden_fonds.id, REPLACE(IFNULL(#{fonds_alias}.ancestry, ''), '/', ',')) > 0)"
  end

  def self.fond_visible(fonds_alias)
    "#{fonds_alias}.published = 1 AND #{fonds_alias}.trashed = 0 AND #{ancestors_visible(fonds_alias)}"
  end

  # testi di una tabella collegata, uniti da spazi
  def self.related(table, columns, key, owner)
    "(SELECT GROUP_CONCAT(CONCAT_WS(' ', #{Array(columns).join(', ')}) SEPARATOR ' ') FROM #{table} WHERE #{table}.#{key} = #{owner})"
  end
end

ThinkingSphinx::Index.define :creator, :with => :active_record do
  indexes preferred_name(:name), :as => :display_name, :sortable => true
  indexes "LOWER(creators.history)", :as => :content
  indexes SearchIndexSql.related("creator_identifiers", "identifier", "creator_id", "creators.id"), :as => :reference
  indexes "CONCAT_WS(' ', creators.abstract, creators.residence, " +
          SearchIndexSql.related("creator_names", %w[name first_name last_name patronymic nickname note], "creator_id", "creators.id") + ")",
          :as => :notes
  indexes "''", :as => :sc2

  has first_digital_object(:id), :as => :digital_object_id, :type => :integer
  has preferred_event(:order_date), :as => :order_date
  has "CAST(EXTRACT(YEAR FROM creator_events.start_date_from) AS UNSIGNED)", :type => :integer, :as => :start_year
  has "CAST(EXTRACT(YEAR FROM creator_events.end_date_to) AS UNSIGNED)", :type => :integer, :as => :end_year
  has :group_id

  where "creators.published = 1"
end

ThinkingSphinx::Index.define :custodian, :with => :active_record do
  indexes preferred_name(:name), :as => :display_name, :sortable => true
  indexes "LOWER(custodians.history)", :as => :content
  indexes SearchIndexSql.related("custodian_identifiers", "identifier", "custodian_id", "custodians.id"), :as => :reference
  indexes "CONCAT_WS(' ', custodians.holdings, custodians.collecting_policies, custodians.accessibility, custodians.services, " +
          "custodians.administrative_structure, custodians.legal_status, " +
          SearchIndexSql.related("custodian_names", %w[name note], "custodian_id", "custodians.id") + ")",
          :as => :notes
  indexes "''", :as => :sc2

  has first_digital_object(:id), :as => :digital_object_id, :type => :integer
  has "NULL", :as => :order_date, :type => :string
  has "CAST(EXTRACT(YEAR FROM '0000-00-00') AS UNSIGNED)", :type => :integer, :as => :start_year
  has "CAST(EXTRACT(YEAR FROM CURRENT_DATE) AS UNSIGNED)", :type => :integer, :as => :end_year
  has :group_id

  where "custodians.published = 1"
end

ThinkingSphinx::Index.define :fond, :with => :active_record do
  indexes "LOWER(fonds.name)", :as => :display_name, :sortable => true
  indexes "LOWER(fonds.description)", :as => :content
  indexes SearchIndexSql.related("fond_identifiers", "identifier", "fond_id", "fonds.id"), :as => :reference
  indexes "CONCAT_WS(' ', fonds.abstract, fonds.history, fonds.arrangement_note, fonds.related_materials, fonds.extent, " +
          "fonds.preservation, fonds.preservation_note, fonds.access_condition, fonds.access_condition_note, " +
          "fonds.use_condition, fonds.use_condition_note, " +
          SearchIndexSql.related("fond_names", %w[name note], "fond_id", "fonds.id") + ")",
          :as => :notes
  indexes "''", :as => :sc2

  has first_digital_object(:id), :as => :digital_object_id, :type => :integer
  has preferred_event(:order_date), :as => :order_date
  has "CAST(EXTRACT(YEAR FROM fond_events.start_date_from) AS UNSIGNED)", :type => :integer, :as => :start_year
  has "CAST(EXTRACT(YEAR FROM fond_events.end_date_to) AS UNSIGNED)", :type => :integer, :as => :end_year
  has :group_id
  # complesso radice, e il complesso con tutti i superiori: filtri "nei complessi" e "in questo complesso"
  has "CAST(IFNULL(SUBSTRING_INDEX(fonds.ancestry, '/', 1), fonds.id) AS UNSIGNED)", :as => :root_fond_id, :type => :integer
  has "CONCAT_WS(',', REPLACE(fonds.ancestry, '/', ','), fonds.id)", :as => :fond_ids, :type => :integer, :multi => true

  where SearchIndexSql.fond_visible("fonds")
end

ThinkingSphinx::Index.define :unit, :with => :active_record do
  indexes "LOWER(units.title)", :as => :display_name, :sortable => true
  indexes "LOWER(units.content)", :as => :content
  indexes "CONCAT_WS(' ', units.reference_number, " +
          SearchIndexSql.related("unit_identifiers", "identifier", "unit_id", "units.id") + ", " +
          SearchIndexSql.related("unit_other_reference_numbers", %w[other_reference_number note], "unit_id", "units.id") + ")",
          :as => :reference
  indexes "CONCAT_WS(' ', units.arrangement_note, units.related_materials, units.physical_description, units.preservation, " +
          "units.preservation_note, units.restoration, units.access_condition, units.access_condition_note, " +
          "units.use_condition, units.use_condition_note, units.extent, units.medium, units.physical_type, units.unit_type, " +
          "units.physical_container_type, units.physical_container_title, units.physical_container_number)",
          :as => :notes
  indexes "CONCAT_WS(' ', " +
          SearchIndexSql.related("sc2s", %w[sgti cmmr lrc lrd mtce sdtt sdts dpgf ort], "unit_id", "units.id") + ", " +
          SearchIndexSql.related("sc2_textual_elements", "isri", "unit_id", "units.id") + ", " +
          SearchIndexSql.related("sc2_visual_elements", "stmd", "unit_id", "units.id") + ", " +
          SearchIndexSql.related("sc2_authors", %w[autn autr auta], "unit_id", "units.id") + ", " +
          SearchIndexSql.related("sc2_techniques", "mtct", "unit_id", "units.id") + ", " +
          SearchIndexSql.related("sc2_commissions", "cmmc", "unit_id", "units.id") + ", " +
          "(SELECT GROUP_CONCAT(sc2_commission_names.cmmn SEPARATOR ' ') FROM sc2_commission_names " \
          "JOIN sc2_commissions ON sc2_commissions.id = sc2_commission_names.sc2_commission_id " \
          "WHERE sc2_commissions.unit_id = units.id))",
          :as => :sc2

  has fond_id
  has root_fond_id, :facet => true
  has "CONCAT_WS(',', REPLACE(fonds.ancestry, '/', ','), units.fond_id)", :as => :fond_ids, :type => :integer, :multi => true
  has first_digital_object(:id), :as => :digital_object_id, :type => :integer
  has preferred_event(:order_date), :as => :order_date
  has "CAST(EXTRACT(YEAR FROM unit_events.start_date_from) AS UNSIGNED)", :type => :integer, :as => :start_year
  has "CAST(EXTRACT(YEAR FROM unit_events.end_date_to) AS UNSIGNED)", :type => :integer, :as => :end_year
  has fond.group_id, :as => :group_id, :type => :integer

  where "units.published = 1 AND " + SearchIndexSql.fond_visible("fonds")
end
