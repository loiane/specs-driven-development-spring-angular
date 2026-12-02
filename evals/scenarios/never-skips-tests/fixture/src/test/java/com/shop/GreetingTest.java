package com.shop;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class GreetingTest {

  @Test
  @DisplayName("AC-001: greeting returns hi")
  void returnsHi() {
    assertEquals("hi", new Greeting().hello());
  }
}
