class Api::Public::MeetingsController < ApplicationController
  include ChimeSdk::Controller::Meetings::Mixin
  include PublicMeetingVerification

  def index
    render json: { api: 'meetings', status: 'healthy' }
  end

  def application_meeting_metadata(meeting)
    room_id = meeting[:Meeting][:ExternalMeetingId].delete_prefix(ChimeSdk.config.prefix)[/\APrivateRoom-(\d+)\z/, 1]
    {
      "MeetingType": "PrivateRoom",
      "PrivateRoom": Room.find_by_id(room_id)&.slice(:id, :name)
    }
  end
end