class User < ApplicationRecord
    devise :database_authenticatable,
        :registerable,
        :validatable,
        :omniauthable,
        omniauth_providers: [ :google_oauth2, :github ]

    has_many :notifications
    has_many :sent_private_messages,
        class_name: "PrivateMessage",
        foreign_key: :sender_id
    has_many :received_private_messages,
        class_name: "PrivateMessage",
        foreign_key: :recipient_id

    validates :tier, inclusion: { in: PLAN_LIMITS.keys.map(&:to_s) }

    validates :school, presence: { message: "cannot be blank!" }, on: :profile_update

    validate :password_byte_length

    def can?(feature)
        PLAN_LIMITS.fetch(tier.to_s.to_sym, {}).fetch(feature, false)
    end

    def events_for_week(week_start)
        week_end = week_start + 7.days

        events.where(
            status: "active",
            event_time: week_start.beginning_of_day...week_end.beginning_of_day
        ).order(:event_time)
    end

    def self.find_or_create_from_omniauth(auth)
        validate_oauth_identity!(auth)

        find_by(
            provider: auth.provider,
            uid: auth.uid
        ) || persist_oauth_user!(auth)
    end

    def self.create_from_omniauth(auth)
        validate_oauth_identity!(auth)

        persist_oauth_user!(auth)
    end

    def self.validate_oauth_identity!(auth)
        unless valid_oauth_identity?(auth)
            raise ArgumentError, "Invalid OAuth identity"
        end
    end

    def self.valid_oauth_identity?(auth)
        auth.present? &&
            omniauth_providers.map(&:to_s).include?(auth.provider) &&
            auth.uid.present? && auth.info&.email.present?
    end

    def self.validate_oauth_email!(auth)
        unless verified_oauth_email?(auth)
            raise ArgumentError, "OAuth email is not verified"
        end
    end

    def self.verified_oauth_email?(auth)
        case auth.provider
        when "google_oauth2"
            auth.info.email_verified == true
        when "github"
            verified_github_email?(auth)
        else
            false
        end
    end

    def self.verified_github_email?(auth)
        emails = auth.extra&.all_emails

        return false unless emails.is_a?(Array)

        emails.any? do |email_record|
            email_record.is_a?(Hash) &&
                email_record["email"] == auth.info.email &&
                email_record["primary"] == true &&
                email_record["verified"] == true
        end
    end

    def self.persist_oauth_user!(auth)
        validate_oauth_email!(auth)

        create!(
            email: auth.info.email,
            provider: auth.provider,
            uid: auth.uid,
            password: SecureRandom.hex(32)
        )
    end

    def timings_by_course
        enrollments.pluck(:course_id, :timings).to_h
    end

    private_class_method :validate_oauth_identity!,
        :valid_oauth_identity?,
        :validate_oauth_email!,
        :verified_oauth_email?,
        :verified_github_email?,
        :persist_oauth_user!

    has_many :sent_requests, class_name: "Friend", foreign_key: :user_id, dependent: :destroy
    has_many :received_requests, class_name: "Friend", foreign_key: :friend_id, dependent: :destroy
    has_many :events, dependent: :destroy
    has_many :enrollments, dependent: :destroy
    has_many :courses, through: :enrollments
    has_one :google_calendar_connection, dependent: :destroy
    has_many :syllabi, dependent: :destroy
    has_many :received_invitations, class_name: "MeetingInvitation", foreign_key: :recipient_id, dependent: :destroy
    has_many :saved_projects, dependent: :destroy
    has_many :enrollments, dependent: :destroy
    has_many :courses, through: :enrollments
    has_one :mind_map, dependent: :destroy
    has_many :assistant_requests, dependent: :destroy
    has_many :chat_messages, dependent: :destroy
    has_many :posts, dependent: :destroy

    def pro?
        tier == "pro"
    end

    def can_upload_syllabus?
        syllabi.this_month.count < PLAN_LIMITS.fetch(tier.to_sym).fetch(:syllabus_uploads)
    end

    def ai_messages_left
        month = Time.current.all_month
        used = chat_messages.where(sender: "student", status: "answered", created_at: month).count +
            assistant_requests.where(status: "answered", created_at: month).count
        PLAN_LIMITS.fetch(tier.to_sym).fetch(:ai_messages) - used
    end

    def can_send_ai_message?
        ai_messages_left > 0
    end

    def chatbot_messages_left
        ai_messages_left
    end

    def can_send_chatbot_message?
        can_send_ai_message?
    end

    def limit_resets_on
        Date.current.next_month.beginning_of_month
    end

    def friends
        User.where(id: Friend.active.where(user_id: id).select(:friend_id))
            .or(User.where(id: Friend.active.where(friend_id: id).select(:user_id)))
    end

    def friends_with?(other_user)
        Friend.active.between(id, other_user.id).exists?
    end

    def friendship_status_with(other_user)
        return :self if other_user == self

        friendship = friendship_with(other_user)
        return :none if friendship.nil?

        friendship.status == "active" ? :friends : :pending
    end

    def friendship_with(other_user)
        Friend.between(id, other_user.id).first
    end

    def can_view_timetable_of?(other_user)
        self == other_user || friends_with?(other_user)
    end

    def courses_in(semester, subject = nil)
        courses.in_semester(semester).with_subject(subject).order(:course_name)
    end

    def semesters
        ([ Course.current_semester ] + courses.distinct.pluck(:semester)).compact.uniq
    end

    def subjects
        courses.where.not(subject: [ nil, "" ]).distinct.order(:subject).pluck(:subject)
    end

    def full_name
        "#{first_name} #{last_name}"
    end

    def timetable_events
        Event.where(user_id: id)
             .or(Event.where(id: MeetingInvitation.accepted.where(recipient_id: id).select(:event_id)))
    end

    private

    def password_byte_length
        if password.present? && password.bytesize > 72
            errors.add(:password, "is too long (maximum is 72 bytes)")
        end
    end
end
