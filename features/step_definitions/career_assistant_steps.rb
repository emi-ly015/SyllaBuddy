module CareerAssistantHelpers
  def assistant_client
    @assistant_client ||= FakeCareerAssistantClient.new
  end

  def visit_with_fake_assistant(path)
    CareerAssistant.client = assistant_client
    visit path
  end

  def add_to_course_list(course_code)
    Enrollment.create!(user: @user, course: Course.find_by!(course_code: course_code))
  end

  def list(text)
    text.split(",").map(&:strip)
  end

  def recommended_project(title)
    find(".recommended-project", text: title)
  end

  def mind_map_course(course_code)
    find(".mind-map-course", text: course_code)
  end

  def ask_for_recommendations(resume: nil, skills: nil)
    attach_file "Resume PDF", fixture_path(resume) if resume
    fill_in "Skills", with: skills if skills
    click_button "Get Recommendations"
  end
end

World(CareerAssistantHelpers)

Given("the assistant will recommend these projects:") do |table|
  assistant_client.projects = table.hashes.map do |row|
    { title: row["title"], description: row["description"], skills: list(row["skills"]) }
  end
end

Given("the assistant will find these concepts:") do |table|
  assistant_client.concepts = table.hashes.map do |row|
    { course: row["course"], concepts: list(row["concepts"]) }
  end
end

Given("the assistant will link these concepts:") do |table|
  assistant_client.links = table.hashes.map { |row| { from: row["from"], to: row["to"] } }
end

Given("the assistant will draft an email with the subject {string} and the body {string}") do |subject, body|
  assistant_client.email = { subject: subject, body: body }
end

Given("another student has saved the project {string}") do |title|
  other_student = User.create!(
    first_name: "Other",
    last_name: "Student",
    email: "other@nyu.edu",
    password: "password123",
    role: "student",
    subscription_tier: "pro"
  )
  SavedProject.create!(user: other_student, title: title, description: "A project", skills: "Ruby")
end

Given("I have added {string} to my course list with a completed syllabus") do |course_code|
  add_to_course_list(course_code)
  create_syllabus("syllabus.pdf", course_code, status: "completed")
end

Given("I have added {string} to my course list without a syllabus") do |course_code|
  add_to_course_list(course_code)
end

Given("I already have a mind map") do
  MindMap.create!(user: @user, data: { courses: [ { course: "CS-UY 4513", concepts: [ "Agile", "Testing", "Rails" ] } ], links: [] })
end

Given("I have already used {int} AI messages this month") do |count|
  count.times { AssistantRequest.create!(user: @user, kind: "cold_email", status: "answered") }
end

Given("I am on the assistant page") do
  visit_with_fake_assistant(assistant_path)
end

When("I go to the assistant page") do
  visit_with_fake_assistant(assistant_path)
end

Given("I am on the mind map page") do
  visit_with_fake_assistant(assistant_mind_map_path)
end

When("I go to the mind map page") do
  visit_with_fake_assistant(assistant_mind_map_path)
end

Given("I am on the cold email page") do
  visit_with_fake_assistant(new_assistant_cold_email_path)
end

When("I upload my resume {string}") do |filename|
  ask_for_recommendations(resume: filename)
end

When("I enter the skills {string} and ask for project recommendations") do |skills|
  ask_for_recommendations(skills: skills)
end

When("I ask for project recommendations with no resume and no skills") do
  ask_for_recommendations
end

When("I ask for project recommendations with the file {string}") do |filename|
  ask_for_recommendations(resume: filename)
end

When("I save the project {string}") do |title|
  within(recommended_project(title)) { click_button "Save Project" }
end

When("I build the mind map") do
  click_button "Build Mind Map"
end

When("I regenerate the mind map") do
  click_button "Regenerate Mind Map"
end

When("I fill in the recipient {string} with the role {string} and the purpose {string}") do |name, role, purpose|
  fill_in "Recipient name", with: name
  fill_in "Role", with: role
  fill_in "Purpose", with: purpose
  click_button "Draft Email"
end

Then("I should see the following recommended projects:") do |table|
  table.hashes.each do |row|
    within(recommended_project(row["title"])) do
      expect(page).to have_content(row["description"])
      list(row["skills"]).each { |skill| expect(page).to have_content(skill) }
    end
  end
end

Then("I should see {string} in my saved projects") do |title|
  expect(page).to have_css("#saved-projects .saved-project", text: title)
end

Then("I should not see {string} in my saved projects") do |title|
  expect(page).to have_no_css("#saved-projects .saved-project", text: title)
end

Then("the mind map should show {string} with the concepts {string}") do |course_code, concepts|
  within(mind_map_course(course_code)) do
    list(concepts).each { |concept| expect(page).to have_content(concept) }
  end
end

Then("the mind map should show {string}") do |course_code|
  expect(page).to have_css(".mind-map-course", text: course_code)
end

Then("the mind map should link {string} and {string}") do |from, to|
  expect(page).to have_css(".mind-map-link[data-from='#{from}'][data-to='#{to}']")
end

Then("I should see the draft subject {string}") do |subject|
  expect(page).to have_field("Subject", with: subject)
end

Then("I should see the draft body {string}") do |body|
  expect(page).to have_field("Body", with: body)
end

Then("the draft subject and body should be editable") do
  expect(page).to have_field("Subject", readonly: false, disabled: false)
  expect(page).to have_field("Body", readonly: false, disabled: false)
end

Then("the assistant should not have been called") do
  expect(assistant_client.calls).to eq(0)
end
