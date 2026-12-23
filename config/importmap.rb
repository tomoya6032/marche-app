# config/importmap.rb

# Pin the application entry so `javascript_importmap_tags` can safely import "application"
pin "application", to: "application.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin_all_from "app/javascript/controllers", under: "controllers"