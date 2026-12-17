class MonthlyWarningReportJob < ApplicationJob
  queue_as :default

  def perform
    TicketMailer.warning_report.deliver_now
  end
end
