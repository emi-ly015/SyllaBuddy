require 'rspec/mocks'
require 'net/http'
require 'json'
require 'uri'
require 'google/apis/calendar_v3'
require 'googleauth'

World(RSpec::Mocks::ExampleMethods)
Around do |scenario, block|
    if scenario.location.file.include?('google_calendar_sync.feature')
        RSpec::Mocks.with_temporary_scope do

            allow(Google::Apis::CalendarV3::CalendarService).to receive(:new) { @fake_google_calendar }
            allow(Net::HTTP).to receive(:post_form).with(URI(GoogleCalendarOauthService::TOKEN_URL), anything).and_return(
                instance_double(
                    Net::HTTPOK,
                    code: '200',
                    body: {
                        access_token: 'fake_access_token',
                        refresh_token: 'fake_refresh_token',
                        expires_in: 3600,
                        token_type: 'Bearer',
                        scope: GoogleCalendarOauthService::SCOPES.join(' ')
                    }.to_json
                )
            )

            allow(Net::HTTP).to receive(:get_response).with(URI(GoogleCalendarOauthService::USERINFO_URL), anything
            ).and_return(
                instance_double(
                    Net::HTTPOK,
                    code: '200',
                    body: {
                        email: 'student@gmail.com',
                        email_verified: true
                    }.to_json
                )
            )

            allow_redirects = page.driver.options[:follow_redirects]
            begin
                block.call
            ensure
                page.driver.options[:follow_redirects] = allow_redirects
            end
        end
    else
        block.call
    end
end
