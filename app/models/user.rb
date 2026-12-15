class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :sizing_scenarios, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address,
            presence: true,
            length: { maximum: 254 },
            uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password,
            length: { minimum: 8, maximum: 72 },
            if: -> { password.present? }
  validates :password_confirmation, presence: true, if: -> { password.present? }
  validates :password, confirmation: true, if: -> { password.present? }
  validate :password_fits_bcrypt_limit

  private

  def password_fits_bcrypt_limit
    return if password.blank? || password.bytesize <= 72

    errors.add(:password, "must be no more than 72 bytes")
  end
end
