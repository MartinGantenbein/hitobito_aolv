Rails.application.routes.draw do
  extend LanguageRouteScope

  get "groups_roles.svg", to: "pages#groups_roles", format: false

  language_scope do
    get "datenschutz", to: "pages#datenschutz"
  end
end
