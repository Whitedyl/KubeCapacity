class AddUserToSizingScenarios < ActiveRecord::Migration[8.1]
  def change
    add_reference :sizing_scenarios, :user, null: false, foreign_key: true
  end
end
