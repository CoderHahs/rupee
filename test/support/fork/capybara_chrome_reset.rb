# Capybara 3.40.0 ends ChromeDriver#reset! with the CDP call
# Storage.clearDataForOrigin(origin: "*"). Chrome 158 rejects "*" as an
# invalid URL, so every system test errors on session reset. Clear cookies
# for the whole browser and the other storage for the app's own origin
# instead. Remove this once a Capybara release fixes the call.
module Fork
  module CapybaraChromeReset
    private
      def execute_cdp(cmd, params = {})
        return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

        super("Network.clearBrowserCookies")
        origin = app_origin
        super(cmd, params.merge(origin: origin)) if origin
      end

      def app_origin
        return Capybara.app_host.chomp("/") if Capybara.app_host.present?

        server = Capybara.current_session.server
        "http://#{server.host}:#{server.port}" if server
      end
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(Fork::CapybaraChromeReset)
