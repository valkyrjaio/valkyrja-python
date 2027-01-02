#
# This file is part of the Valkyrja Framework package.
#
# Copyright (c) 2016-present Melech Mizrachi
#
# Released under the MIT License. See LICENSE.md for details.
#

from pathlib import Path

import pytest
from valkyrja.forseti.checkout.checkout import Checkout
from valkyrja.forseti.manifest.manifest import Manifest
from valkyrja.forseti.vector.vector_loader import VectorLoader
from valkyrja.forseti.vector.vector_parity import VectorParity
from valkyrja.forseti.vector.vector_reporter import VectorReporter

CHECKOUT = Checkout.from_environment()

MANIFEST = Manifest(Path("parity.json"))

PARITY = VectorParity(CHECKOUT, MANIFEST)


def test_the_checkout_is_at_the_pinned_revision() -> None:
    VectorReporter.assert_outcome(PARITY.pinned_revision())


def test_the_manifest_declares_only_known_components() -> None:
    VectorReporter.assert_outcome(PARITY.known_components())


def test_the_manifest_declares_only_known_adapters() -> None:
    VectorReporter.assert_outcome(PARITY.known_adapters())


@pytest.mark.parametrize("component", VectorLoader(CHECKOUT, MANIFEST).get_known_components())
def test_each_operation_of_a_component_has_a_consumer(component: str) -> None:
    VectorReporter.assert_outcome(PARITY.consumers(component, PARITY.get_consumed_operations(Path("tests"))))
