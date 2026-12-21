class AddApprovalTimestampsToStockOrders < ActiveRecord::Migration[8.1]
  def change
    add_column :stock_orders, :approver_1_approved_at, :datetime
    add_column :stock_orders, :approver_2_approved_at, :datetime
  end
end
