class AppConfig < ApplicationRecord
  validates :key, presence: true, uniqueness: true

  %w[group_email warning_report_email].each do |config_key|
    define_singleton_method(config_key) do
      find_by(key: config_key)&.value
    end

    define_singleton_method("#{config_key}=") do |val|
      find_or_initialize_by(key: config_key).update!(value: val)
    end
  end
end
