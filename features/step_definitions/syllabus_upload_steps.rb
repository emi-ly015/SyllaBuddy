module SyllabusUploadHelpers
  def syllabi_this_month
    Syllabus.where(user: @user, created_at: Time.current.all_month).count
  end

  def extraction_jobs_for(syllabus)
    ActiveJob::Base.queue_adapter.enqueued_jobs.select do |job|
      job["job_class"] == "ExtractSyllabusEventsJob" &&
        job["arguments"].first == { "_aj_globalid" => syllabus.to_global_id.to_s }
    end
  end
end

World(SyllabusUploadHelpers)

Before do
  ActiveJob::Base.queue_adapter = :test
  ActiveJob::Base.queue_adapter.enqueued_jobs.clear
end

Given("I am not signed in") do
end

Given("I have already uploaded {int} syllabi this month") do |count|
  count.times { create_syllabus("syllabus.pdf", "CS-UY 4513", status: "completed") }
end

Given("Gemini will extract the following events:") do |table|
  @gemini_events = table.hashes.map { |row| event_attributes(row) }
end

Given("Gemini will extract no events") do
  @gemini_events = []
end

Given("the extraction has not finished yet") do
  expect(latest_syllabus.status).to eq("processing")
end

Given("the extraction finishes successfully") do
  @gemini_events ||= [ event_attributes("title" => "Midterm Exam", "date" => "2026-10-15", "time" => "10:00 AM", "type" => "exam") ]
  GeminiSyllabusExtractor.client = FakeGeminiClient.new(events: @gemini_events)
  ExtractSyllabusEventsJob.perform_now(latest_syllabus)
end

Given("the extraction fails") do
  GeminiSyllabusExtractor.client = FakeGeminiClient.new(error: "Gemini request timed out")
  ExtractSyllabusEventsJob.perform_now(latest_syllabus)
end

Given("I am on the upload syllabus page") do
  visit new_syllabus_path
end

When("I go to the upload syllabus page") do
  visit new_syllabus_path
end

Given("I am on the status page for my latest syllabus") do
  visit syllabus_path(latest_syllabus)
end

When("I go to the status page for my latest syllabus") do
  visit syllabus_path(latest_syllabus)
end

When("I upload the file {string} for {string}") do |filename, course_code|
  select course_code, from: "Course"
  attach_file "Syllabus PDF", fixture_path(filename)
  click_button "Upload Syllabus"
end

When("I upload an {int} MB PDF for {string}") do |megabytes, course_code|
  large_pdf = Tempfile.new([ "large_syllabus", ".pdf" ])
  large_pdf.binmode
  large_pdf.write("%PDF-1.4\n")
  large_pdf.write("0" * megabytes * 1024 * 1024)
  large_pdf.flush

  select course_code, from: "Course"
  attach_file "Syllabus PDF", large_pdf.path
  click_button "Upload Syllabus"
ensure
  large_pdf&.close!
end

When("I press the {string} button") do |button|
  click_button button
end

Then("I should be on the status page for my latest syllabus") do
  expect(page).to have_current_path(syllabus_path(latest_syllabus))
end

Then("I should still be on the upload syllabus page") do
  expect(page).to have_field("Syllabus PDF")
  expect(page).to have_button("Upload Syllabus")
end

Then("I should be on the sign-in page") do
  expect(page).to have_current_path(new_user_session_path)
end

Then("I should see the status {string}") do |status|
  expect(page).to have_css("#syllabus-status", text: status)
end

Then("the event {string} should be labeled {string}") do |title, label|
  expect(event_row(title)).to have_css(".event-label", text: label)
end

Then("the event {string} should not be labeled {string}") do |title, label|
  expect(event_row(title)).to have_no_css(".event-label", text: label)
end

Then("no syllabus should be saved") do
  expect(Syllabus.count).to eq(0)
end

Then("I should (still )have {int} syllabi this month") do |count|
  expect(syllabi_this_month).to eq(count)
end

Then("an extraction job should be queued for my latest syllabus") do
  expect(extraction_jobs_for(latest_syllabus)).not_to be_empty
end

Then("only one extraction job should be queued for my latest syllabus") do
  expect(extraction_jobs_for(latest_syllabus).size).to eq(1)
end
