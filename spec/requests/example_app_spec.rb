# Specs of the example Rails application that hardens what it exposes
describe "Example Rails application", type: :request do
  let(:api_root_path) { "/api/v1" }

  before do
    @user = create(:user)
    @room = create(:room)
    @room.add_member(@user)
  end

  describe "GET /rooms" do
    it "returns rooms in HTML without sign-in" do
      get "/rooms"
      expect(response).to have_http_status(200)
    end

    it "requires sign-in in JSON" do
      get "/rooms.json"
      expect(response).to have_http_status(401)
    end
  end

  describe "GET /api/v1/rooms" do
    it "returns 401 without sign-in" do
      get "#{api_root_path}/rooms"
      expect(response).to have_http_status(401)
    end

    it "returns members without their email addresses to signed-in users" do
      post "#{api_root_path}/auth/sign_in", params: { email: @user.email, password: "password" }
      auth_headers = response.header.slice("access-token", "client", "uid")
      get "#{api_root_path}/rooms", headers: auth_headers
      expect(response).to have_http_status(200)
      member = JSON.parse(response.body).find { |room| room["id"] == @room.id }["members"].first
      expect(member).to eq({ "id" => @user.id, "name" => @user.name })
    end
  end

  describe "public API routes" do
    def route_of(path, method)
      Rails.application.routes.recognize_path(path, method: method)
    rescue ActionController::RoutingError
      nil
    end

    it "routes only show of attendees" do
      expect(route_of("#{api_root_path}/public/meetings/meeting-id/attendees/attendee-id", :get)).to include(action: "show")
      expect(route_of("#{api_root_path}/public/meetings/meeting-id/attendees", :get)).to be_nil
      expect(route_of("#{api_root_path}/public/meetings/meeting-id/attendees/attendee-id", :delete)).to be_nil
    end
  end

  describe "public API" do
    before do
      @app_meeting_id   = "01234567-89ab-cdef-ghij-klmnopqrstuv"
      @other_meeting_id = "81234567-89ab-cdef-ghij-klmnopqrstuv"
      meeting = ->(meeting_id, external_meeting_id) {
        media_placement = %i[audio_host_url audio_fallback_url signaling_url turn_control_url screen_data_url screen_viewing_url screen_sharing_url event_ingestion_url].index_with("dummy")
        { meeting: { meeting_id: meeting_id, external_meeting_id: external_meeting_id, media_region: "us-east-1", media_placement: media_placement } }
      }
      client = Aws::ChimeSDKMeetings::Client.new(stub_responses: true)
      client.stub_responses(:get_meeting, -> (context) {
        case context.params[:meeting_id]
        when @app_meeting_id then meeting.(@app_meeting_id, "#{ChimeSdk.config.prefix}PrivateRoom-#{@room.id}")
        when @other_meeting_id then meeting.(@other_meeting_id, "OtherApp-production-Meeting-1")
        else 'NotFoundException'
        end
      })
      client.stub_responses(:delete_meeting, {})
      client.stub_responses(:get_attendee, { attendee: { external_user_id: "#{ChimeSdk.config.prefix}User-#{@user.id}", attendee_id: "attendee-id" } })
      ChimeSdk::MeetingCoordinator.reset_client(client)
    end

    it "deletes a meeting of a private room of this application" do
      delete "#{api_root_path}/public/meetings/#{@app_meeting_id}"
      expect(response).to have_http_status(204)
    end

    it "does not delete a meeting of other applications" do
      delete "#{api_root_path}/public/meetings/#{@other_meeting_id}"
      expect(response).to have_http_status(404)
    end

    it "returns an attendee of a meeting of a private room of this application" do
      get "#{api_root_path}/public/meetings/#{@app_meeting_id}/attendees/attendee-id"
      expect(response).to have_http_status(200)
      expect(JSON.parse(response.body)["Attendee"]["ApplicationMetadata"]["User"]).to eq({ "id" => @user.id, "name" => @user.name })
    end

    it "does not return an attendee of a meeting of other applications" do
      get "#{api_root_path}/public/meetings/#{@other_meeting_id}/attendees/attendee-id"
      expect(response).to have_http_status(404)
    end
  end
end
