require "rails_helper"

RSpec.describe Syllabus, type: :model do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }

  def pdf(filename, content_type: "application/pdf")
    { io: File.open(Rails.root.join("features/fixtures", filename)), filename: filename, content_type: content_type }
  end

  def syllabus_with(file)
    Syllabus.new(user: user, course: course, file: file)
  end

  it "is valid with a readable PDF" do
    expect(syllabus_with(pdf("syllabus.pdf"))).to be_valid
  end

  it "starts with the processing status" do
    syllabus = syllabus_with(pdf("syllabus.pdf"))
    syllabus.save!

    expect(syllabus.status).to eq("processing")
  end

  it "is invalid without a file" do
    syllabus = Syllabus.new(user: user, course: course)

    expect(syllabus).not_to be_valid
    expect(syllabus.errors.full_messages).to include("Syllabus must be a PDF file")
  end

  it "rejects a file that is not a PDF" do
    syllabus = syllabus_with(pdf("notes.txt", content_type: "text/plain"))

    expect(syllabus).not_to be_valid
    expect(syllabus.errors.full_messages).to include("Syllabus must be a PDF file")
  end

  it "rejects an empty PDF" do
    syllabus = syllabus_with(pdf("empty.pdf"))

    expect(syllabus).not_to be_valid
    expect(syllabus.errors.full_messages).to include("The PDF file is empty")
  end

  it "rejects a PDF that cannot be read" do
    syllabus = syllabus_with(pdf("corrupted.pdf"))

    expect(syllabus).not_to be_valid
    expect(syllabus.errors.full_messages).to include("The PDF file could not be read")
  end

  it "rejects a PDF larger than 10 MB" do
    big = StringIO.new("%PDF-1.4\n" + "0" * 11.megabytes)
    syllabus = syllabus_with({ io: big, filename: "big.pdf", content_type: "application/pdf" })

    expect(syllabus).not_to be_valid
    expect(syllabus.errors.full_messages).to include("Syllabus must be 10 MB or smaller")
  end

  it "only counts syllabi created this month" do
    syllabus_with(pdf("syllabus.pdf")).save!
    old = syllabus_with(pdf("syllabus.pdf"))
    old.save!
    old.update_column(:created_at, 1.month.ago)

    expect(Syllabus.this_month.count).to eq(1)
  end
end
