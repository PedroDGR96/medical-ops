class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  private

  def owner?
    user.owner?
  end

  def admin?
    user.admin?
  end

  def receptionist?
    user.receptionist?
  end

  def doctor?
    user.doctor?
  end

  def staff?
    owner? || admin? || receptionist? || doctor?
  end
end
