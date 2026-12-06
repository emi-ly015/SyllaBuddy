# ensures that mocked Google and GitHub responses do not leak into subsequent Cucumber scenarios
Around do |_scenario, block|
  previous_test_mode = OmniAuth.config.test_mode
  previous_mock_auth = OmniAuth.config.mock_auth.dup

  begin
    block.call
  ensure
    OmniAuth.config.test_mode = previous_test_mode
    OmniAuth.config.mock_auth.replace(previous_mock_auth)
  end
end
