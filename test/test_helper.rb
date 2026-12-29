ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../../config/environment', __FILE__)

# I test scrivono e cancellano dati: mai sul database di produzione
db_name = ActiveRecord::Base.connection_db_config.database.to_s
abort "I test girano solo su un database il cui nome finisce con _test (ora: #{db_name})" unless db_name.end_with?('_test')

require 'rails/test_help'

# Dati di prova creati in ogni test (e annullati alla fine: test transazionali).
# In archivista i dati sono di sola lettura per le pagine: qui si scrivono con gli stessi modelli.
module TestData
  def create_group(name, attrs = {})
    Group.create!({ name: name, short_name: name.parameterize, site_caption: name }.merge(attrs))
  end

  def create_fond(name, parent: nil, published: true, trashed: false, group: @group, **attrs)
    fond = Fond.new({ name: name, group_id: group&.id, published: published, trashed: trashed }.merge(attrs))
    fond.parent = parent if parent
    fond.position ||= (parent ? parent.children.count : 0) + 1
    fond.save!
    fond
  end

  def create_unit(fond, title, published: true, **attrs)
    @sequence = @sequence.to_i + 1
    Unit.create!({ fond_id: fond.id, root_fond_id: fond.root_id, title: title, published: published,
                   position: @sequence, sequence_number: @sequence }.merge(attrs))
  end

  def create_creator(name, published: true, group: @group, **attrs)
    creator = Creator.create!({ creator_type: 'C', published: published, group_id: group&.id }.merge(attrs))
    CreatorName.create!(creator_id: creator.id, name: name, preferred: true, qualifier: 'A')
    creator
  end

  def create_custodian(name, published: true, group: @group, **attrs)
    custodian = Custodian.create!({ published: published, group_id: group&.id }.merge(attrs))
    CustodianName.create!(custodian_id: custodian.id, name: name, preferred: true, qualifier: 'OT')
    custodian
  end

  def create_project(name, published: true, group: @group, **attrs)
    Project.create!({ name: name, published: published, group_id: group&.id }.merge(attrs))
  end
end

class ActiveSupport::TestCase
  include TestData
end
