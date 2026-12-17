require "rails_helper"

RSpec.describe MonthlyWarningReportJob, type: :job do
  describe "#perform" do
    it "delivers the warning_report email" do
      mailer_double = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
      expect(TicketMailer).to receive(:warning_report).and_return(mailer_double)
      expect(mailer_double).to receive(:deliver_now)

      described_class.perform_now
    end
  end
end
