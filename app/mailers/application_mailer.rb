class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("GMAIL_ADDRESS", "mimamorilab@gmail.com")
  layout "mailer"
end
