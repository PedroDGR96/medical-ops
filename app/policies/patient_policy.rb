class PatientPolicy < ApplicationPolicy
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

  private

  def front_desk?
    owner? || admin? || receptionist?
  end
end
