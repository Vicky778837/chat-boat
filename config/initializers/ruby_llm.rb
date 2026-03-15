RubyLLM.configure do |config|
  config.openai_api_key = Rails.application.credentials.dig(:openrouter_api_key)
  config.openai_api_base = "https://openrouter.ai/api/v1"
  config.use_new_acts_as = true
end
