class TicketMailer < ApplicationMailer
  def new_ticket(ticket)
    @ticket = ticket
    @school = @ticket.school

    # Gather recipients: App config group email + all school emails for this school
    recipients = []

    group_email = AppConfig.group_email
    recipients << group_email if group_email.present?

    if @school.present?
      school_emails = @school.school_emails.pluck(:email)
      recipients.concat(school_emails)
    end

    recipients << @ticket.teacher_email if @ticket.teacher_email.present?

    recipients = recipients.compact.uniq

    return if recipients.empty?

    mail(
      to: recipients,
      subject: "New Ticket Created ##{@ticket.id}"
    )
  end

  def new_comment(comment)
    @comment = comment
    @ticket = comment.ticket.reload
    @school = @ticket.school

    # Fetch comments excluding system logs
    @comments = @ticket.comments.where.not(comment_type: :system_log).order(created_at: :desc)

    # Gather recipients: App config group email + all school emails for this school
    recipients = []

    group_email = AppConfig.group_email
    recipients << group_email if group_email.present?

    if @school.present?
      school_emails = @school.school_emails.pluck(:email)
      recipients.concat(school_emails)
    end

    recipients << @ticket.teacher_email if @ticket.teacher_email.present?

    recipients = recipients.compact.uniq

    return if recipients.empty?

    mail(
      to: recipients,
      subject: "Update on Ticket ##{@ticket.id} - Status: #{@ticket.status.humanize}"
    )
  end

  def warning_report
    recipient = AppConfig.warning_report_email
    return if recipient.blank?

    @report_date = Time.current
    @new_case_warnings = Ticket.new_case_warnings
                               .includes(:school, :location, :issue_type, :assignee, equipment: :equipment_category)
                               .order(created_at: :asc)
    @in_progress_warnings = Ticket.in_progress_warnings
                                  .includes(:school, :location, :issue_type, :assignee, equipment: :equipment_category)
                                  .order(updated_at: :asc)
    @total_warnings = @new_case_warnings.size + @in_progress_warnings.size

    if @total_warnings.positive?
      warning_ticket_ids = @new_case_warnings.map(&:id) + @in_progress_warnings.map(&:id)
      csv_data = Ticket.to_csv(Ticket.where(id: warning_ticket_ids).order(created_at: :asc))
      attachments["ticket_warning_report_#{@report_date.strftime('%Y-%m-%d')}.csv"] = {
        mime_type: "text/csv",
        content: csv_data
      }
    end

    mail(
      to: recipient,
      subject: "Monthly Ticket Warning Report (#{@report_date.strftime('%B %Y')}) - #{@total_warnings} #{'Ticket'.pluralize(@total_warnings)}"
    )
  end
end
