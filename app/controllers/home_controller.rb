class HomeController < ApplicationController
  before_action :authenticate_user!
  before_action :store_last_index_path, only: [ :index ]

  def index
    if current_user.school?
      @tickets = current_user.reported_tickets.not_completed.includes(:location, { equipment: :equipment_category }, :issue_type).order(created_at: :desc)
    else
      use_assigned_schools = current_user.admin? ? current_user.assigned_schools.any? : current_user.employee?

      base_tickets = if current_user.contractor?
        current_user.assigned_tickets.where(status: :in_progress)
      elsif use_assigned_schools
        Ticket.where(school_id: current_user.assigned_schools.select(:id)).not_completed
      else
        Ticket.all.not_completed
      end

      allowed_schools = if use_assigned_schools
        current_user.assigned_schools
      elsif current_user.contractor?
        User.joins(:reported_tickets).where(tickets: { id: base_tickets.select(:id) }).distinct
      else
        User.school
      end

      tickets_by_school_id = base_tickets
        .where(school_id: allowed_schools.select(:id))
        .includes(:location, { equipment: :equipment_category }, :issue_type)
        .order(created_at: :desc)
        .group_by(&:school_id)

      sorted_states = User.states.keys.sort_by { |state_key| state_key.titleize.downcase }

      @states_data = sorted_states.map do |state_key|
        state_schools = allowed_schools
          .where(state: state_key)
          .select("users.*, LOWER(users.name) AS lower_name")
          .order(Arel.sql("lower_name ASC"))

        active_schools = state_schools.map do |school|
          school_tickets = tickets_by_school_id.fetch(school.id, [])

          active_count = school_tickets.count { |t| t.new_case? || t.in_progress? }
          { school: school, tickets: school_tickets } if active_count > 0
        end.compact

        { state: state_key, schools: active_schools } if active_schools.any?
      end.compact
    end
  end

  private

  def store_last_index_path
    session[:last_tickets_path] = request.fullpath if request.format.html?
  end
end
