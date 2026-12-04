class ApiDeveloper < ApplicationRecord
  has_secure_password
  has_many :api_sessions, dependent: :destroy
  normalizes :name, with: ->(name) { name.strip }
  validates :name, presence: true, uniqueness: true
  validates :password, length: { minimum: 15 }, allow_nil: true
end
