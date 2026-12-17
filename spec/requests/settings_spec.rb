require "rails_helper"

RSpec.describe "Settings", type: :request do
  let(:school) { create(:user, :school) }

  before do
    sign_in school
  end

  describe "PATCH /setting" do
    it "adds a new school email" do
      expect {
        patch setting_path, params: {
          user: {
            school_emails_attributes: {
              "0" => { id: school.school_emails.first.id, email: school.school_emails.first.email },
              "1" => { email: "second@school.edu.my" }
            }
          }
        }
      }.to change { school.school_emails.reload.count }.by(1)

      expect(school.school_emails.pluck(:email)).to include("second@school.edu.my")
      expect(response).to redirect_to(edit_setting_path)
    end

    it "removes an existing school email when _destroy is set and at least one remains" do
      extra_email = create(:school_email, school: school, email: "remove-me@school.edu.my")
      keep_email = school.school_emails.first

      expect {
        patch setting_path, params: {
          user: {
            school_emails_attributes: {
              "0" => { id: keep_email.id, email: keep_email.email, _destroy: "false" },
              "1" => { id: extra_email.id, email: extra_email.email, _destroy: "1" }
            }
          }
        }
      }.to change { school.school_emails.reload.count }.by(-1)

      expect(SchoolEmail.exists?(extra_email.id)).to be false
      expect(response).to redirect_to(edit_setting_path)
    end

    context "when signed in as an admin" do
      let(:admin_user) { create(:user, :employee, :admin, email: "admin@example.com") }

      before do
        sign_in admin_user
      end

      it "saves the warning_report_email setting" do
        patch setting_path, params: {
          app_config: { warning_report_email: "reports@example.com" },
          user: { name: admin_user.name, username: admin_user.username, email: admin_user.email }
        }

        expect(AppConfig.warning_report_email).to eq("reports@example.com")
        expect(response).to redirect_to(edit_setting_path)
      end

      it "clears the warning_report_email setting when submitted blank" do
        AppConfig.warning_report_email = "reports@example.com"

        patch setting_path, params: {
          app_config: { warning_report_email: "   " },
          user: { name: admin_user.name, username: admin_user.username, email: admin_user.email }
        }

        expect(AppConfig.warning_report_email).to be_nil
        expect(response).to redirect_to(edit_setting_path)
      end
    end

    context "when signed in as a non-admin" do
      it "does not update warning_report_email" do
        AppConfig.warning_report_email = "original@example.com"

        patch setting_path, params: {
          app_config: { warning_report_email: "attacker@example.com" },
          user: { name: school.name }
        }

        expect(AppConfig.warning_report_email).to eq("original@example.com")
      end
    end
  end
end
