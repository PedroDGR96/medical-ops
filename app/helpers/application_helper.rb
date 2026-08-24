module ApplicationHelper
  def format_money(amount)
    number_to_currency(amount, locale: :"pt-BR")
  end

  def format_datetime(datetime)
    return nil unless datetime

    Time.use_zone(business_timezone) { I18n.l(datetime.in_time_zone, format: :br) }
  end

  def format_date(date)
    return nil unless date

    Time.use_zone(business_timezone) { I18n.l(date.to_date, format: :short_br) }
  end

  def business_timezone
    Current.business&.timezone.presence || Rails.application.config.time_zone || "UTC"
  end

  def nav_link_class(active)
    base = "rounded-md px-3 py-1.5 text-sm font-medium"
    active ? "#{base} bg-brand-50 text-brand-700 dark:bg-brand-950 dark:text-brand-300" : "#{base} text-slate-600 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800"
  end

  BADGE_CLASSES = {
    "completed" => "bg-emerald-100 text-emerald-800 dark:bg-emerald-900 dark:text-emerald-200",
    "confirmed" => "bg-sky-100 text-sky-800 dark:bg-sky-900 dark:text-sky-200",
    "scheduled" => "bg-amber-100 text-amber-800 dark:bg-amber-900 dark:text-amber-200",
    "cancelled" => "bg-red-100 text-red-800 dark:bg-red-900 dark:text-red-200",
    "no_show" => "bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-300"
  }.freeze

  def status_badge(status)
    tag.span(t("appointments.statuses.#{status}"),
             class: "inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium #{BADGE_CLASSES.fetch(status, BADGE_CLASSES['no_show'])}")
  end
end
