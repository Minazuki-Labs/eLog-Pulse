require "rails_helper"

RSpec.describe StockOrderMailer, type: :mailer do
  describe "approval_required" do
    let(:approver_1) { create(:user, :employee, name: "Alice Tan") }
    let(:approver_2) { create(:user, :employee, name: "Bob Lim", email: "bob@example.com") }
    let(:recipient) { approver_2 }
    let(:approved_at) { Time.zone.local(2026, 12, 19, 10, 30, 0) }
    let(:stock_order) do
      create(
        :stock_order,
        approver_1: approver_1,
        approver_2: approver_2,
        approver_1_approved_at: approved_at,
        approver_2_approved_at: nil
      )
    end

    let(:mail) { described_class.approval_required(stock_order, recipient) }

    it "lists managers who have approved along with their approval date" do
      body = (mail.html_part ? mail.html_part.body : mail.body).to_s

      expect(body).to include("Approvals")
      expect(body).to include("Alice Tan")
      expect(body).to include("19 Dec 2026, 10:30 AM")
      expect(body).not_to match(/Approved by:.*Bob Lim/m)
    end

    it "omits the Approvals section when no manager has approved yet" do
      stock_order.update!(approver_1_approved_at: nil)

      body = (mail.html_part ? mail.html_part.body : mail.body).to_s
      expect(body).not_to include("Approvals")
    end
  end
end
