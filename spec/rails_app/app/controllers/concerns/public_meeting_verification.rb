# Verification of meetings for the public API called from Amazon Chime SDK React Meeting Demo application.
# The public API accepts meetings of the private rooms of this application only, not any meeting in the AWS account.
# Anyone who knows the meeting id of a private room can still use the public API, so authorize access to meetings in your applications.
module PublicMeetingVerification
  protected

  def verify_meeting_request_id?
    true
  end

  def verify_meeting(meeting)
    unless meeting.dig(:Meeting, :ExternalMeetingId).to_s.match?(/\A#{Regexp.escape(ChimeSdk.config.prefix)}PrivateRoom-\d+\z/)
      raise ChimeSdk::Controller::MeetingNotFoundError, "Meeting not found"
    end
    meeting
  end
end
