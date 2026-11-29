# test/HTTP/Methods_test.rb

require_relative '../helper'

describe "HTTP::Methods" do
  it "groups the methods sent without a body" do
    _(HTTP::Methods::WITHOUT_BODY).must_equal(%i{get delete head options trace})
  end

  it "groups the methods sent with a body" do
    _(HTTP::Methods::WITH_BODY).must_equal(%i{post put patch})
  end

  it "remains reachable under the deprecated METHODS name" do
    without_deprecation_warnings do
      _(HTTP::METHODS).must_equal(HTTP::Methods)
    end
  end

  it "remains reachable under the deprecated VERBS name" do
    without_deprecation_warnings do
      _(HTTP::VERBS).must_equal(HTTP::Methods)
    end
  end
end

describe "HTTP::Retry::METHODS" do
  it "lists the idempotent methods retried by default" do
    _(HTTP::Retry::METHODS).must_equal(%i{get head options put delete trace})
  end

  it "remains reachable under the deprecated VERBS name" do
    without_deprecation_warnings do
      _(HTTP::Retry::VERBS).must_equal(HTTP::Retry::METHODS)
    end
  end
end
