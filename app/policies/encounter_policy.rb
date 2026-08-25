class EncounterPolicy < ApplicationPolicy
  def index?
    staff?
  end

  def show?
    staff?
  end

  def new?
    clinical?
  end

  def create?
    clinical?
  end

  def edit?
    clinical?
  end

  def update?
    clinical?
  end

  private

  # Clinical notes are authored by clinicians; admins manage exceptions.
  def clinical?
    doctor? || admin? || owner?
  end
end
