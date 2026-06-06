RubyLLM.configure do |config|
  config.openai_api_key = OpenAIConfig[:api_key]
  config.default_model = OpenAIConfig[:chat_model]
  config.default_embedding_model = OpenAIConfig[:embedding_model]
  config.use_new_acts_as = true
end
