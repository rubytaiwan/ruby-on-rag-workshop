# frozen_string_literal: true

class ChatWithDocAgent < RubyLLM::Agent
  chat_model Chat

  inputs :search_result_info

  instructions { prompt("instructions") }

  tools { search_result_info.tool_available ? [ DocumentSearch ] : [] }

  temperature { OpenAIConfig[:temperature] }

  params { { max_tokens: OpenAIConfig[:max_tokens] } }
end
