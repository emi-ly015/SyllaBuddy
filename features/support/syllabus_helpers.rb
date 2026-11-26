module SyllabusHelpers
  def fixture_path(filename)
    Rails.root.join("features/fixtures", filename)
  end

  def latest_syllabus
    Syllabus.where(user: @user).order(:created_at).last
  end

  def create_syllabus(filename, course_code, status:, user: @user)
    Syllabus.create!(
      user: user,
      course: Course.find_by!(course_code: course_code),
      status: status,
      file: { io: File.open(fixture_path(filename)), filename: filename, content_type: "application/pdf" }
    )
  end

  def event_attributes(row)
    time = row["date"].present? && row["time"].present? ? Time.zone.parse("#{row['date']} #{row['time']}") : nil
    { event_name: row["title"].presence, event_time: time, event_type: row["type"].presence }
  end

  def event_row(title)
    find(".extracted-event", text: title)
  end
end

World(SyllabusHelpers)
