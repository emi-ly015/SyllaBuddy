require 'rspec/mocks'
require 'net/http'
require 'json'

Around do |scenario, block|
    if scenario.location.file.include?('google_calendar_sync.feature')
        RSpec::Mocks.with_temporary_scope do
            RSpec::Mocks.allow_message(
                Net::HTTP,
                :post_form
            ).and_return(
                RSpec::Mocks::Double.new(
                    'Google token response',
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

            RSpec::Mocks.allow_message(
                Net::HTTP,
                :get_response
            ).and_return(
                RSpec::Mocks::Double.new(
                    'Google account response',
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
            block.call
        end
    else
        block.call
    end
end