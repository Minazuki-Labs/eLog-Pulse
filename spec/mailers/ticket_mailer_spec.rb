require "rails_helper"

RSpec.describe TicketMailer, type: :mailer do
  describe "new_comment" do
    let(:school) do
      create(
        :user,
        role: :school,
        state: :selangor,
        email: nil,
        school_emails_attributes: [ { email: "school@example.com" } ]
      )
    end
    let(:author) { create(:user, role: :employee) }
    let(:location) { create(:location, school: school) }
    let(:equipment) { create(:equipment, location: location) }
    let(:issue_type) { create(:issue_type) }
    let(:ticket) do
      create(
        :ticket,
        school: school,
        location: location,
        equipment: equipment,
        issue_type: issue_type,
        teacher_name: "Jane Doe",
        teacher_phone_number: "0123456789",
        teacher_email: "teacher@example.com",
        status: :new_case
      )
    end
    let(:comment) do
      create(
        :comment,
        ticket: ticket,
        user: author,
        body: "Hi there",
        jobsheet: "JS-001",
        comment_type: :user_note
      )
    end
    let(:mail) { TicketMailer.new_comment(comment) }

    before do
      allow(AppConfig).to receive(:group_email).and_return("group@example.com")
    end

    it "renders the headers" do
      expect(mail.subject).to eq("Update on Ticket ##{ticket.id} - Status: New case")
      expect(mail.to).to include("group@example.com", "school@example.com", "teacher@example.com")
      expect(mail.from).to eq([ "elog@multiple.com.my" ])
    end

    it "renders the body" do
      expect(mail.body.encoded).to include("Hi there")
    end
  end

  describe "warning_report" do
    let(:school) do
      create(
        :user,
        :school,
        name: "SMK Taman",
        school_emails_attributes: [ { email: "school@example.com" } ]
      )
    end
    let(:location) { create(:location, school: school, name: "Lab 1") }
    let(:equipment) { create(:equipment, location: location) }
    let(:issue_type) { create(:issue_type, name: "Display Issue") }

    context "when warning_report_email is blank" do
      before do
        allow(AppConfig).to receive(:warning_report_email).and_return(nil)
      end

      it "does not send an email" do
        mail = TicketMailer.warning_report
        expect(mail.message).to be_a(ActionMailer::Base::NullMail)
      end
    end

    context "when warning_report_email is configured" do
      before do
        allow(AppConfig).to receive(:warning_report_email).and_return("reports@example.com")
      end

      it "sends an all-clear email without CSV attachment when there are 0 warning tickets" do
        create(:ticket, school: school, location: location, equipment: equipment, issue_type: issue_type, status: :new_case, created_at: Time.current)

        mail = TicketMailer.warning_report

        expect(mail.to).to eq([ "reports@example.com" ])
        expect(mail.subject).to include("0 Tickets")
        expect(mail.body.encoded).to include("All clear!")
        expect(mail.attachments).to be_empty
      end

      it "includes 3-day new_case and 14-day in_progress warning tickets and attaches CSV" do
        new_case_warn = create(
          :ticket,
          school: school,
          location: location,
          equipment: equipment,
          issue_type: issue_type,
          status: :new_case,
          created_at: 10.days.ago
        )
        in_progress_warn = create(
          :ticket,
          school: school,
          location: location,
          equipment: equipment,
          issue_type: issue_type,
          status: :in_progress,
          created_at: 30.days.ago,
          updated_at: 25.days.ago
        )
        fresh_ticket = create(
          :ticket,
          school: school,
          location: location,
          equipment: equipment,
          issue_type: issue_type,
          status: :new_case,
          created_at: Time.current
        )
        completed_old = create(
          :ticket,
          school: school,
          location: location,
          equipment: equipment,
          issue_type: issue_type,
          status: :completed,
          created_at: 30.days.ago,
          updated_at: 25.days.ago
        )

        mail = TicketMailer.warning_report

        expect(mail.to).to eq([ "reports@example.com" ])
        expect(mail.subject).to include("2 Tickets")

        html_body = mail.html_part.body.decoded
        expect(html_body).to match(/##{new_case_warn.id}\b/)
        expect(html_body).to match(/##{in_progress_warn.id}\b/)
        expect(html_body).not_to match(/##{fresh_ticket.id}\b/)
        expect(html_body).not_to match(/##{completed_old.id}\b/)

        expect(mail.attachments.size).to eq(1)
        csv_attachment = mail.attachments.first
        expect(csv_attachment.filename).to match(/\Aticket_warning_report_\d{4}-\d{2}-\d{2}\.csv\z/)
        expect(csv_attachment.body.decoded).to include(new_case_warn.id.to_s, in_progress_warn.id.to_s)
        expect(csv_attachment.body.decoded).not_to include(fresh_ticket.id.to_s, completed_old.id.to_s)
      end
    end
  end
end
