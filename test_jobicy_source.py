import unittest

from main import JobicySource, set_demo_failure_mode


class JobicySourceContractTests(unittest.TestCase):
    def setUp(self):
        set_demo_failure_mode("none")

    def test_jobicy_api_url_is_valid_for_public_api(self):
        self.assertIn("https://jobicy.com/api/v2/remote-jobs", JobicySource.API_URL)
        self.assertNotIn("platform+engineer", JobicySource.API_URL)
        self.assertLess(len(JobicySource.API_URL), 250)

    def test_jobicy_source_fetches_real_jobs(self):
        source = JobicySource()
        jobs = source.fetch_jobs()
        self.assertIsInstance(jobs, list)
        self.assertGreater(len(jobs), 0)


if __name__ == "__main__":
    unittest.main()
