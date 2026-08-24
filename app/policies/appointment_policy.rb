class AppointmentPolicy < ApplicationPolicy
  def index?
    staff?
  end

  def show?
    staff?
  end

  def new?
    front_desk?
  end

  def create?
    front_desk?
  end

  def edit?
    front_desk?
  end

  def update?
    front_desk?
  end

  private

  # Doctors consult the agenda but the desk owns scheduling.
  def front_desk?
    owner? || admin? || receptionist?
  end
end
