Archiweb::Application.routes.draw do

  # Controlli di salute (Kubernetes, Docker)
  get 'up',       :to => 'health#show'
  get 'up/ready', :to => 'health#ready'


  # Motori di ricerca
  get 'robots.txt',  :to => 'sitemaps#robots', :format => false
  get 'sitemap.xml', :to => 'sitemaps#index', :format => false
  get 'sitemaps/:section-:page.xml', :to => 'sitemaps#show', :format => false, :constraints => { :section => /[a-z_]+/, :page => /[1-9]\d{0,5}/ }

  root :to => 'site#index'
  get 'credits', :to => 'site#credits'
  get 'search', :to => 'search#index'
  get 'search/export', :to => 'search#export'
  get 'timeline', :to => 'timeline#index'
  get 'searchunavailable', :to => 'search#searchunavailable'

  get 'fonds/:fond_id/units', :to => 'units#index'

  resources :fonds, :only => [:index, :show] do
    member do
      get 'tree'
    end
    resources :units, :only => [:index, :show] do
      collection do
        get 'list'
      end
    end
  end
  resources :creators, :only => [:index, :show]
  resources :custodians, :only => [:index, :show]
  resources :institutions, :only => [:index, :show]
  resources :document_forms, :only => [:index, :show]
  resources :projects, :only => [:index, :show]

  resources :groups, :only => [:index, :show] do
    get 'credits', :to => 'groups#credits'
    get 'search', :to => 'search#index'
    get 'search/export', :to => 'search#export'
    get 'timeline', :to => 'timeline#index'
    get 'searchunavailable', :to => 'search#searchunavailable'

    resources :fonds, :only => [:index, :show] do
      member do
        get 'tree'
      end
      resources :units, :only => [:index, :show] do
        collection do
          get 'list'
        end
      end
    end
    resources :creators, :only => [:index, :show]
    resources :custodians, :only => [:index, :show]
    resources :institutions, :only => [:index, :show]
    resources :document_forms, :only => [:index, :show]
    resources :projects, :only => [:index, :show]
  end

  # The priority is based upon order of creation:
  # first created -> highest priority.

  # Sample of regular route:
  #   match 'products/:id' => 'catalog#view'
  # Keep in mind you can assign values other than :controller and :action

  # Sample of named route:
  #   match 'products/:id/purchase' => 'catalog#purchase', :as => :purchase
  # This route can be invoked with purchase_url(:id => product.id)

  # Sample resource route (maps HTTP verbs to controller actions automatically):
  #   resources :products

  # Sample resource route with options:
  #   resources :products do
  #     member do
  #       get 'short'
  #       post 'toggle'
  #     end
  #
  #     collection do
  #       get 'sold'
  #     end
  #   end

  # Sample resource route with sub-resources:
  #   resources :products do
  #     resources :comments, :sales
  #     resource :seller
  #   end

  # Sample resource route with more complex sub-resources
  #   resources :products do
  #     resources :comments
  #     resources :sales do
  #       get 'recent', :on => :collection
  #     end
  #   end

  # Sample resource route within a namespace:
  #   namespace :admin do
  #     # Directs /admin/products/* to Admin::ProductsController
  #     # (app/controllers/admin/products_controller.rb)
  #     resources :products
  #   end

  # You can have the root of your site routed with "root"
  # just remember to delete public/index.html.
  # root :to => 'welcome#index'

  # See how all your routes lay out with "rake routes"

  # This is a legacy wild controller route that's not recommended for RESTful applications.
  # Note: This route will make all actions in every controller accessible via GET requests.
  # match ':controller(/:action(/:id))(.:format)'
end
