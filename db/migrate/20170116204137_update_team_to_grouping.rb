class UpdateTeamToGrouping < ActiveRecord::Migration[4.2]
  def change
    execute "UPDATE groups SET type = 'Group::Grouping', layer_group_id = parent_id WHERE type = 'Group::Team' and id not in (select group_id from roles where type in ('Group::Team::Leader', 'Group::Team::Administrator'));"
    execute "UPDATE groups SET layer_group_id = (SELECT layer_group_id FROM groups parent WHERE parent.id = groups.parent_id) WHERE type = 'Group::Grouping' AND parent_id IS NOT NULL;"
    execute "UPDATE roles set type = 'Group::Grouping::Member' where type = 'Group::Team::Member' and group_id in (select id from groups where type = 'Group::Grouping');"
    execute "UPDATE roles set type = 'Group::Grouping::ExternalMember' where type = 'Group::Team::ExternalMember' and group_id in (select id from groups where type = 'Group::Grouping');"
  end
  
  def down
    execute "UPDATE groups SET type = 'Group::Team', layer_group_id = id WHERE type = 'Group::Grouping';"
  end
end
