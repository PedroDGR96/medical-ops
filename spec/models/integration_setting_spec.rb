require "rails_helper"

RSpec.describe IntegrationSetting, type: :model do
  let(:business) { create(:business) }

  describe "validations" do
    it "rejects an unknown provider_key" do
      Tenancy.with_business(business) do
        setting = described_class.new(business: business, provider_key: "teleport", credentials: {})

        expect(setting.valid?).to be(false)
        expect(setting.errors[:provider_key]).to be_present
      end
    end

    it "requires provider_key to be unique per business" do
      Tenancy.with_business(business) do
        create(:integration_setting, business: business, provider_key: "maps")
        duplicate = described_class.new(business: business, provider_key: "maps", credentials: {})

        expect(duplicate.valid?).to be(false)
        expect(duplicate.errors[:provider_key]).to be_present
      end
    end

    it "allows the same provider_key in a different business" do
      other = create(:business)

      Tenancy.with_business(business) do
        first = described_class.new(business: business, provider_key: "maps", credentials: {})
        expect(first.valid?).to be(true)
      end

      Tenancy.with_business(other) do
        second = described_class.new(business: other, provider_key: "maps", credentials: {})
        expect(second.valid?).to be(true)
      end
    end
  end

  describe "credentials normalization" do
    it "defaults nil credentials to an empty hash" do
      setting = Tenancy.with_business(business) do
        create(:integration_setting, business: business, provider_key: "fiscal", credentials: nil)
      end

      expect(setting.credentials).to eq({})
    end

    it "stores credentials encrypted at rest" do
      Tenancy.with_business(business) do
        setting = create(:integration_setting, business: business,
                          credentials: { api_key: "plaintext-secret" })

        raw = IntegrationSetting.find(setting.id).read_attribute_before_type_cast("credentials")
        expect(raw).not_to include("plaintext-secret")
        expect(setting.credentials).to eq("api_key" => "plaintext-secret")
      end
    end

    it "scopes enabled settings" do
      Tenancy.with_business(business) do
        create(:integration_setting, business: business, provider_key: "maps", enabled: true)
        create(:integration_setting, business: business, provider_key: "fiscal", enabled: false)

        expect(described_class.enabled.map(&:provider_key)).to eq(%w[maps])
      end
    end
  end
end
