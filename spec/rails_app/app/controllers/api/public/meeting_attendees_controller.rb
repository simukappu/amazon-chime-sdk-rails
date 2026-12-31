class Api::Public::MeetingAttendeesController < ApplicationController
  include ChimeSdk::Controller::Attendees::Mixin
  include PublicMeetingVerification

  def application_attendee_metadata(attendee)
    user_id = attendee[:Attendee][:ExternalUserId].delete_prefix(ChimeSdk.config.prefix)[/\AUser-(\d+)\z/, 1]
    {
      "AttendeeType": "User",
      "User": User.find_by_id(user_id)&.slice(:id, :name)
    }
  end
end